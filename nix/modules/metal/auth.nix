_: {
  # Accounts from auth.nix (sys.people), passwords from sops (import the sops aspect too).
  flake.modules.nixos.auth =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (config.sys) people;
    in
    {
      assertions =
        lib.mapAttrsToList (name: person: {
          assertion = person.admin -> person.passwordKey != null;
          message =
            "auth.nix: ${name} is an admin and needs a passwordKey."
            + " wheel requires a password, so a locked account can never sudo.";
        }) people
        ++ [
          {
            assertion = people ? ${config.sys.user};
            message =
              "sys.user is \"${config.sys.user}\", which auth.nix does not declare."
              + " The seat has to be a real account: it autologins.";
          }
        ];

      users.users = lib.mapAttrs (name: person: {
        isNormalUser = true;
        shell = lib.mkIf (person.shell != null) pkgs.${person.shell};
        inherit (person) uid;
        extraGroups = person.groups ++ lib.optionals person.admin ([ "wheel" ] ++ config.sys.adminGroups);

        openssh.authorizedKeys.keys = person.keys;

        hashedPasswordFile = lib.mkIf (
          person.passwordKey != null
        ) config.sops.secrets."password-${name}".path;
        hashedPassword = lib.mkIf (person.passwordKey == null) "!";
      }) people;

      sops.secrets = lib.mapAttrs' (
        name: person:
        lib.nameValuePair "password-${name}" {
          key = person.passwordKey;
          neededForUsers = true;
        }
      ) (lib.filterAttrs (_: person: person.passwordKey != null) people);
    };
}
