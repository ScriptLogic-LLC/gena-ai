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
export TG_BUNNY_STORAGE_ZONE="your-storage-zone"
export TG_BUNNY_EDGE_NODE="your-edge-node"
export TG_BUNNY_ACCESS_KEY="your-access-key"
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
export TG_BUNNY_STORAGE_ZONE="your-storage-zone"
export TG_BUNNY_EDGE_NODE="your-edge-node"
export TG_BUNNY_ACCESS_KEY="your-access-key"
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

#### 1. Pull Zone Configuration
```hcl
# Pull zone with deny-by-default rules
resource "bunny_pullzone" "this" {
  name       = "secure-pullzone"
  origin_url = "https://your-origin.com"
  
  # Deny-by-default rules
  deny_by_default = true
  
  # Allowlist specific URLs
  allowlist {
    url = "https://your-origin.com/*
  }
}
```

#### 2. Edge Node Configuration
```hcl
# Edge node configuration
resource "bunny_edge_node" "this" {
  zone_id   = "your-zone-id"
  edge_name   = "your-edge-node"
  
  # Security settings
  deny_by_default = true
  allowlist = [
    "https://your-origin.com/*
  ]
}
```

#### 3. Storage Zone Configuration
```hcl
# Storage zone configuration
resource "bunny_storage_zone" "this" {
  name          = "storage-zone"
  description   = "Backup storage zone"
  storage_class = "standard"
  
  # Retention policy
  retention_days = 365
  
  # Access control
  access_control = "private"
}
```

## CLI Integration

### Enable Bunny Controls
```bash
# Enable Bunny module in CI
gena modules enable bunny/pullzone-controls

# Or via Terraform variables
export TG_BUNNY_STORAGE_ZONE="your-storage-zone"
export TG_BUNNY_EDGE_NODE="your-edge-node"
export TG_BUNNY_ACCESS_KEY="your-access-key"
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

- [ ] Pull zone with deny-by-default
- [ ] Edge node configured with allowlist
- [ ] Storage zone configured with retention
- [ ] Access control set to private
- [ ] Rate limiting configured
- [ ] Cache control configured

## Getting Started Checklist

- [ ] Create Bunny.net account
- [ ] Create storage zone
- [ ] Create edge node
- [ ] Configure pull zone with deny-by-default
- [ ] Configure edge node with allowlist
- [ ] Configure storage zone with retention
- [ ] Enable Bunny module in CI
- [ ] Configure CLI variables
- [ ] Run initial CI pipeline
- [ ] Review SARIF/conftest artifacts
- [ ] Enable additional judges as needed
