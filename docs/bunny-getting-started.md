# Bunny.net Getting Started

Bunny.net is a edge network and storage solution. This guide covers the Bunny.net getting started setup for the Controls-as-Code engine.

## Bunny.net Getting Started

### Prerequisites
- Bunny.net account
- SSH access to your server
- Familiarity with Bunny.net storage and edge nodes

### Getting Started

#### 1. Account Setup
1. Sign up at [bunny.net](https://bunny.net)
2. Create a storage zone
3. Create an edge node
4. Note your zone ID and access key

#### 2. Configuration
Update your `.env` file with Bunny credentials:
```bash
export BUNNYNET_API_KEY="your-api-key"
export TG_BUNNY_ORIGIN_URL="https://your-origin.com"
```

#### 3. Module Configuration
The Bunny.net module (`bunny/pullzone-controls`) pins the `BunnyWay/bunnynet` provider
(`~> 0.20`); the canonical registry source is `BunnyWay/bunnynet`, not the old
`BunnyWay/terraform-provider-bunny` repo name.

```bash
# Repository module:
module "pullzone_controls" {
  source     = "./modules/bunny/pullzone-controls"
  org        = "acme"
  env        = "dev"
  origin_url = "https://example.com"
}

# Or a raw resource (provider "bunnynet"):
resource "bunnynet_pullzone" "this" {
  name = "acme-dev"

  origin {
    type = "OriginUrl"
    url  = "https://example.com"
  }

  routing {
    tier = "Standard"
  }
}
```

### CLI Integration

> Full CLI reference: [cli.md](cli.md).

#### Enable Bunny Controls
```bash
# Enable Bunny module in CI
gena modules enable bunny/pullzone-controls

# Or via Terraform variables
export BUNNYNET_API_KEY="your-api-key"
export TG_BUNNY_ORIGIN_URL="https://your-origin.com"
```

### CLI Commands
```bash
# List all leaf configs
gena leafs list

# Enable/disable specific leaf
gena leafs enable aws/scp-baseline
gena leafs disable aws/scp-baseline

# List all modules
gena modules list

# Enable/disable modules
gena modules enable aws/scp-deny-baseline
gena modules disable aws/scp-deny-baseline
```

### Security Best Practices

#### 1. Pull Zone (deny-by-default)
```hcl
resource "bunnynet_pullzone" "secure" {
  name = "secure-pullzone"

  origin {
    type = "OriginUrl"
    url  = "https://your-origin.com"
  }

  routing {
    tier = "Standard"
  }

  # Fail closed: token auth + hotlink/referer protection on by default.
  token_auth_enabled = true
  block_no_referer   = true
  block_root_path    = true
}
```

#### 2. Storage Zone (private access)
```hcl
resource "bunnynet_storage_zone" "secure" {
  name      = "secure-storage"
  zone_tier = "Edge"
  region    = "DE"
}
```

#### 3. Edge rules (deny-by-default allowlists)
Attach deny-by-default edge rules to the pull zone via `bunnynet_pullzone_edgerule`,
`bunnynet_pullzone_waf_rule`, `bunnynet_pullzone_ratelimit_rule`, and
`bunnynet_pullzone_access_list`; drive allowlists from `tfvars` so policy stays decoupled.

## CLI Integration

### Enable Bunny Controls
```bash
# Enable Bunny module in CI
gena modules enable bunny/pullzone-controls

# Or via Terraform variables
export BUNNYNET_API_KEY="your-api-key"
export TG_BUNNY_ORIGIN_URL="https://your-origin.com"
```

### CLI Commands for Bunny
```bash
# List leaf configs
gena leafs list

# Enable/disable leaf configs
gena leafs enable aws/scp-baseline
gena leafs disable aws/scp-baseline

# List all modules
gena modules list

# Enable/disable modules
gena modules enable aws/scp-deny-baseline
gena modules disable aws/scp-deny-baseline
```

## Security Checklist

- [ ] Pull zone with token auth + hotlink protection (deny-by-default)
- [ ] Storage zone created (private access)
- [ ] Edge rules attached (WAF / rate limit / access list)
- [ ] Cache control configured

## Getting Started Checklist

- [ ] Create Bunny.net account
- [ ] Create storage zone
- [ ] Configure pull zone with deny-by-default
- [ ] Attach edge rules (WAF / rate limit / access list)
- [ ] Enable Bunny module in CI
- [ ] Configure CLI variables (BUNNYNET_API_KEY)
- [ ] Run initial CI pipeline
- [ ] Review SARIF/conftest artifacts
- [ ] Enable additional judges as needed
