# 1. Deploy Virginia Stack
module "virginia_stack" {
  source = "./modules/server_stack"
  providers = { aws = aws.virginia }

  region_name = "us-east-1"
  vpc_cidr    = "10.1.0.0/16"
  public_key  = var.public_key_material
  domain_name = var.domain_name
}

# 2. Deploy Mumbai Stack
module "mumbai_stack" {
  source = "./modules/server_stack"
  providers = { aws = aws.mumbai }

  region_name = "ap-south-1"
  vpc_cidr    = "10.2.0.0/16"
  public_key  = var.public_key_material
  domain_name = var.domain_name
}

# 3. Deploy Ireland Stack
module "ireland_stack" {
  source = "./modules/server_stack"
  providers = { aws = aws.ireland }

  region_name = "eu-west-1"
  vpc_cidr    = "10.3.0.0/16"
  public_key  = var.public_key_material
  domain_name = var.domain_name
}

# -----------------------------------------------------------------------------
# GLOBAL ACCELERATOR (The "One IP" Solution)
# -----------------------------------------------------------------------------
resource "aws_globalaccelerator_accelerator" "example" {
  name            = "global-app-accelerator"
  ip_address_type = "IPV4"
  enabled         = true
}

# Listener for HTTP (80)
resource "aws_globalaccelerator_listener" "http" {
  accelerator_arn = aws_globalaccelerator_accelerator.example.id
  protocol        = "TCP"

  # FIX: Changed 'port_ranges' to 'port_range'
  port_range {
    from_port = 80
    to_port   = 80
  }
}

# Listener for HTTPS (443)
resource "aws_globalaccelerator_listener" "https" {
  accelerator_arn = aws_globalaccelerator_accelerator.example.id
  protocol        = "TCP"

  # FIX: Changed 'port_ranges' to 'port_range'
  port_range {
    from_port = 443
    to_port   = 443
  }
}

# Endpoint Group: Virginia
resource "aws_globalaccelerator_endpoint_group" "virginia" {
  listener_arn = aws_globalaccelerator_listener.http.id
  endpoint_group_region = "us-east-1"
  endpoint_configuration {
    endpoint_id = module.virginia_stack.alb_arn
    weight      = 100
    client_ip_preservation_enabled = true
  }
}

# Endpoint Group: Mumbai
resource "aws_globalaccelerator_endpoint_group" "mumbai" {
  listener_arn = aws_globalaccelerator_listener.http.id
  endpoint_group_region = "ap-south-1"
  endpoint_configuration {
    endpoint_id = module.mumbai_stack.alb_arn
    weight      = 100
    client_ip_preservation_enabled = true
  }
}

# Endpoint Group: Ireland
resource "aws_globalaccelerator_endpoint_group" "ireland" {
  listener_arn = aws_globalaccelerator_listener.http.id
  endpoint_group_region = "eu-west-1"
  endpoint_configuration {
    endpoint_id = module.ireland_stack.alb_arn
    weight      = 100
    client_ip_preservation_enabled = true
  }
}

# -----------------------------------------------------------------------------
# ROUTE 53 DNS (The Final Connection)
# -----------------------------------------------------------------------------

# 1. Find your Hosted Zone (assumes you own awsimmortal.xyz in this account)
data "aws_route53_zone" "main" {
  name         = "app.awsimmortal.xyz"
  private_zone = false
}

# 2. Create the Alias Record for ga.app.awsimmortal.xyz
resource "aws_route53_record" "ga_app" {
  zone_id = data.aws_route53_zone.main.zone_id
  name    = "ga.app.awsimmortal.xyz"
  type    = "A"

  alias {
    name                   = aws_globalaccelerator_accelerator.example.dns_name
    zone_id                = aws_globalaccelerator_accelerator.example.hosted_zone_id
    evaluate_target_health = true
  }
}