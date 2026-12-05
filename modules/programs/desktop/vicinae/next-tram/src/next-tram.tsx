// The route, the stop number on the pole and up or down come from the tram/*
// secrets (hosts/desktop). TramTracker's stop IDs are per direction, so the ID
// is looked up from the route's stop list. The endpoints are the ones
// tramtracker.com.au's own pages call: unofficial, no key.

import { readFileSync } from "node:fs";
import { useCallback, useEffect, useRef, useState } from "react";
import {
  Action,
  ActionPanel,
  Color,
  Icon,
  Keyboard,
  List,
  Toast,
  showToast,
} from "@vicinae/api";

const api = "https://tramtracker.com.au/Controllers";
// sops-nix's default path for tram/*.
const secrets = "/run/secrets/tram";
const refreshMs = 30_000;

type Config = { route: string; flag: string; up: boolean };

type Stop = { id: number; name: string; heading: string };

type Tram = {
  VehicleNo: number;
  Destination: string;
  PredictedArrivalDateTime: string;
  IsLowFloorTram: boolean;
  AirConditioned: boolean;
  TramClass?: string;
  OccupancyLevel?: string;
  HasDisruption: boolean;
  DisruptionMessage?: { Messages?: unknown[] };
  HasPlannedOccupation: boolean;
  PlannedOccupationMessage?: string;
  HasSpecialEvent: boolean;
  SpecialEventMessage?: string;
};

function readConfig(): Config {
  const read = (key: string) => {
    try {
      return readFileSync(`${secrets}/${key}`, "utf8").trim();
    } catch {
      throw new Error(`No ${secrets}/${key}: add tram/${key} to the host's secrets.yaml.`);
    }
  };
  const route = read("route");
  const flag = read("stop");
  const direction = read("direction");
  // Up runs from the route's outer end in towards the city.
  if (direction !== "up" && direction !== "down") {
    throw new Error(`tram/direction is "${direction}"; it should be up or down.`);
  }
  return { route, flag, up: direction === "up" };
}

async function get<T>(path: string, params: Record<string, string>): Promise<T> {
  const res = await fetch(`${api}/${path}?${new URLSearchParams(params)}`, {
    signal: AbortSignal.timeout(10_000),
  });
  if (!res.ok) throw new Error(`TramTracker answered ${res.status}.`);
  return (await res.json()) as T;
}

async function findStop({ route, flag, up }: Config): Promise<Stop> {
  type Entry = { StopNo: number; StopName: string };
  const stops = await get<{ ResponseObject: Entry[] | null }>("GetStopsByRouteAndDirection.ashx", {
    r: route,
    u: String(up),
  });
  // StopName is the pole number then the name: "41 Woodlands Ave & Melville Rd".
  const prefix = `${flag.toLowerCase()} `;
  const stop = stops.ResponseObject?.find((s) => s.StopName.toLowerCase().startsWith(prefix));
  if (!stop) {
    throw new Error(`Route ${route} has no stop ${flag} going ${up ? "up" : "down"}.`);
  }
  const info = await get<{ ResponseObject: { CityDirection: string | null } | null }>(
    "GetStopInformation.ashx",
    { s: String(stop.StopNo) },
  );
  return { id: stop.StopNo, name: stop.StopName, heading: info.ResponseObject?.CityDirection ?? "" };
}

async function predict(stop: Stop, route: string): Promise<Tram[]> {
  const res = await get<{ responseObject: Tram[] | null }>("GetNextPredictionsForStop.ashx", {
    stopNo: String(stop.id),
    routeNo: route,
    isLowFloor: "false",
  });
  return res.responseObject ?? [];
}

// "/Date(1796445948000+1100)/": epoch milliseconds, then the UTC offset.
const arrival = (t: Tram) => new Date(Number(/\((\d+)/.exec(t.PredictedArrivalDateTime)?.[1]));

const clock = (d: Date) =>
  d.toLocaleTimeString("en-AU", { hour: "2-digit", minute: "2-digit", hour12: false });

type Occupancy = { text: string; icon: Icon; color: Color };

// GTFS-realtime's occupancy levels, as a filling circle.
const occupancies: Record<string, Occupancy> = {
  EMPTY: { text: "Empty", icon: Icon.CircleProgress25, color: Color.Green },
  MANY_SEATS_AVAILABLE: { text: "Many seats", icon: Icon.CircleProgress25, color: Color.Green },
  FEW_SEATS_AVAILABLE: { text: "Few seats", icon: Icon.CircleProgress50, color: Color.Yellow },
  STANDING_ROOM_ONLY: { text: "Standing room", icon: Icon.CircleProgress75, color: Color.Orange },
  CRUSHED_STANDING_ROOM_ONLY: { text: "Crowded", icon: Icon.CircleProgress100, color: Color.Red },
  FULL: { text: "Full", icon: Icon.CircleProgress100, color: Color.Red },
  NOT_ACCEPTING_PASSENGERS: { text: "Not taking passengers", icon: Icon.XMarkCircleFilled, color: Color.Red },
};

const occupancy = (t: Tram): Occupancy | undefined => occupancies[t.OccupancyLevel ?? ""];

function urgency(min: number): Color {
  if (min <= 2) return Color.Red;
  if (min <= 6) return Color.Orange;
  return Color.Green;
}

// The disruption feed's message shape isn't published; take a bare string or
// the first string field.
function text(m: unknown): string | undefined {
  if (typeof m === "string") return m;
  if (m && typeof m === "object") {
    return Object.values(m).find((v): v is string => typeof v === "string" && v.length > 20);
  }
  return undefined;
}

function notices(trams: Tram[]): string[] {
  const all = trams.flatMap((t) => [
    ...(t.HasDisruption ? (t.DisruptionMessage?.Messages ?? []).map(text) : []),
    t.HasPlannedOccupation ? t.PlannedOccupationMessage : undefined,
    t.HasSpecialEvent ? t.SpecialEventMessage : undefined,
  ]);
  return [...new Set(all.filter((m): m is string => !!m))];
}

export default function NextTram() {
  const [config, setConfig] = useState<Config>();
  const [stop, setStop] = useState<Stop>();
  const [trams, setTrams] = useState<Tram[]>();
  const [error, setError] = useState<string>();
  const [loading, setLoading] = useState(true);
  const [showingDetail, setShowingDetail] = useState(false);
  const [now, setNow] = useState(Date.now());

  // Refs, so refresh stays the same function and the timers aren't reset by
  // every fetch.
  const resolved = useRef<{ config: Config; stop: Stop }>(undefined);
  const hasTrams = useRef(false);

  const refresh = useCallback(async () => {
    setLoading(true);
    try {
      if (!resolved.current) {
        const c = readConfig();
        resolved.current = { config: c, stop: await findStop(c) };
        setConfig(resolved.current.config);
        setStop(resolved.current.stop);
      }
      setTrams(await predict(resolved.current.stop, resolved.current.config.route));
      hasTrams.current = true;
      setError(undefined);
    } catch (e) {
      const message = e instanceof Error ? e.message : String(e);
      // Keep the last trams up and say so, rather than blanking the list.
      if (hasTrams.current) {
        await showToast({ style: Toast.Style.Failure, title: "Couldn't refresh", message });
      } else {
        setError(message);
      }
    } finally {
      setNow(Date.now());
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    refresh();
    const fetching = setInterval(refresh, refreshMs);
    // Minutes count down between fetches.
    const ticking = setInterval(() => setNow(Date.now()), 10_000);
    return () => {
      clearInterval(fetching);
      clearInterval(ticking);
    };
  }, [refresh]);

  const actions = (extra?: React.ReactNode) => (
    <ActionPanel>
      <Action
        title={showingDetail ? "Hide Details" : "Show Details"}
        icon={Icon.AppWindowSidebarRight}
        shortcut={{ modifiers: ["ctrl"], key: "d" }}
        onAction={() => setShowingDetail((v) => !v)}
      />
      <Action
        title="Refresh"
        icon={Icon.ArrowClockwise}
        shortcut={Keyboard.Shortcut.Common.Refresh}
        onAction={refresh}
      />
      {extra}
    </ActionPanel>
  );

  const route = config?.route ?? "";

  return (
    <List
      isLoading={loading}
      isShowingDetail={showingDetail}
      navigationTitle={stop ? `Route ${route} · Stop ${stop.name}` : "Next Tram"}
      searchBarPlaceholder="Filter by destination"
      actions={actions()}
    >
      {error && (
        <List.EmptyView
          icon={{ source: Icon.Warning, tintColor: Color.Red }}
          title="No trams"
          description={error}
          actions={actions()}
        />
      )}
      {!error && trams?.length === 0 && (
        <List.EmptyView icon={Icon.Train} title="No trams predicted" actions={actions()} />
      )}

      {stop && trams && trams.length > 0 && (
        <List.Section title={`Route ${route} · ${stop.name}`} subtitle={stop.heading}>
          {trams.map((t) => {
            const at = arrival(t);
            const min = Math.floor((at.getTime() - now) / 60_000);
            const due = min < 1 ? "Now" : `${min} min`;
            const seats = occupancy(t);
            return (
              <List.Item
                key={`${t.VehicleNo}-${t.PredictedArrivalDateTime}`}
                icon={{ source: Icon.Train, tintColor: urgency(min) }}
                title={t.Destination}
                subtitle={`${clock(at)} · Tram ${t.VehicleNo}`}
                keywords={[t.Destination]}
                accessories={[
                  ...(seats
                    ? [{ icon: { source: seats.icon, tintColor: seats.color }, text: seats.text, tooltip: "Occupancy" }]
                    : []),
                  ...(t.AirConditioned ? [{ icon: Icon.Snowflake, tooltip: "Air-conditioned" }] : []),
                  ...(t.IsLowFloorTram ? [{ text: "Low floor", tooltip: "Step-free boarding" }] : []),
                  { tag: { value: due, color: urgency(min) }, tooltip: `Arrives ${clock(at)}` },
                ]}
                detail={
                  <List.Item.Detail
                    markdown={`## ${t.Destination}\n\n**${due === "Now" ? "Arriving now" : `In ${due}`}**, at ${clock(at)}`}
                    metadata={
                      <List.Item.Detail.Metadata>
                        <List.Item.Detail.Metadata.Label title="Route" text={route} />
                        <List.Item.Detail.Metadata.Label title="Tram" text={`No. ${t.VehicleNo}`} />
                        {t.TramClass && (
                          <List.Item.Detail.Metadata.Label title="Class" text={t.TramClass} />
                        )}
                        <List.Item.Detail.Metadata.Separator />
                        <List.Item.Detail.Metadata.Label
                          title="Low floor"
                          text={t.IsLowFloorTram ? "Yes" : "No"}
                        />
                        <List.Item.Detail.Metadata.Label
                          title="Air-conditioned"
                          text={t.AirConditioned ? "Yes" : "No"}
                        />
                        <List.Item.Detail.Metadata.Label
                          title="Occupancy"
                          text={seats?.text ?? "Unknown"}
                          icon={seats && { source: seats.icon, tintColor: seats.color }}
                        />
                      </List.Item.Detail.Metadata>
                    }
                  />
                }
                actions={actions(
                  <Action.CopyToClipboard
                    title="Copy Departure"
                    content={`Route ${route} to ${t.Destination}, ${clock(at)} from ${stop.name}`}
                  />,
                )}
              />
            );
          })}
        </List.Section>
      )}

      {trams && notices(trams).length > 0 && (
        <List.Section title="Notices">
          {notices(trams).map((n) => (
            <List.Item
              key={n}
              icon={{ source: Icon.Megaphone, tintColor: Color.Yellow }}
              title={n}
              detail={<List.Item.Detail markdown={n} />}
              actions={actions(<Action.CopyToClipboard title="Copy Notice" content={n} />)}
            />
          ))}
        </List.Section>
      )}
    </List>
  );
}
