{
  "name": "zeaz.dev",
  "policies": [
    {
      "effect": "allow",
      "permission_groups": [
        {{PERMISSION_GROUPS_ZEAZ_DEV}}
      ],
      "resources": {
        "com.cloudflare.api.account.zone.{{ZONE_ID_92D9BF}}": "*"
      }
    },
    {
      "effect": "allow",
      "permission_groups": [
        {{PERMISSION_GROUPS_ZEAZ_DEV}}
      ],
      "resources": {
        "com.cloudflare.api.account.{{ACCOUNT_ID_9AFD03}}": {
          "com.cloudflare.api.account.zone.*": "*"
        }
      }
    },
    {
      "effect": "allow",
      "permission_groups": [
        {{PERMISSION_GROUPS_ZEAZ_SERVICE}}
      ],
      "resources": {
        "com.cloudflare.api.account.{{ACCOUNT_ID_9AFD03}}": "*"
      }
    }
  ],
  "condition": {},
  "not_before": null,
  "expires_on": null
}
