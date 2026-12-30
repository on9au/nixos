{...}: {
  # Caps Lock: Ctrl held, Esc tapped; Left Shift+Caps is a real Caps Lock.
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = ["*"];
      settings = {
        main = {
          capslock = "overload(control, esc)";
          # keyd sends left shift for both shifts otherwise.
          rightshift = "rightshift";
        };
        shift.capslock = "capslock";
      };
    };
  };
}
