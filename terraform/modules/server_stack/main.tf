# -----------------------------------------------------------------------------
# 1. DATA LOOKUPS (AZs, AMI, Certificate)
# -----------------------------------------------------------------------------
data "aws_availability_zones" "available" {
  state = "available"
}

data "aws_ami" "latest_al2023" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

# Find the existing certificate in this specific region
data "aws_acm_certificate" "cert" {
  domain      = var.domain_name
  statuses    = ["ISSUED"]
  most_recent = true
}

# -----------------------------------------------------------------------------
# 2. NETWORK: VPC, 2 Subnets, IGW
# -----------------------------------------------------------------------------
resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags = { Name = "vpc-${var.region_name}" }
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags   = { Name = "igw-${var.region_name}" }
}

resource "aws_subnet" "public_1" {
  vpc_id                  = aws_vpc.this.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, 1)
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true
  tags = { Name = "subnet-1-${var.region_name}" }
}

resource "aws_subnet" "public_2" {
  vpc_id                  = aws_vpc.this.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, 2)
  availability_zone       = data.aws_availability_zones.available.names[1]
  map_public_ip_on_launch = true
  tags = { Name = "subnet-2-${var.region_name}" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }
  tags = { Name = "rt-${var.region_name}" }
}

resource "aws_route_table_association" "pub_1" {
  subnet_id      = aws_subnet.public_1.id
  route_table_id = aws_route_table.public.id
}
resource "aws_route_table_association" "pub_2" {
  subnet_id      = aws_subnet.public_2.id
  route_table_id = aws_route_table.public.id
}

# -----------------------------------------------------------------------------
# 3. SECURITY GROUPS (Allow Everything as requested)
# -----------------------------------------------------------------------------
resource "aws_security_group" "allow_all" {
  name        = "allow-all-${var.region_name}"
  description = "Allow all inbound and outbound traffic"
  vpc_id      = aws_vpc.this.id

  ingress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# -----------------------------------------------------------------------------
# 4. LOAD BALANCER (ALB)
# -----------------------------------------------------------------------------
resource "aws_lb" "this" {
  name               = "alb-${var.region_name}"
  internal           = true
  load_balancer_type = "application"
  security_groups    = [aws_security_group.allow_all.id]
  subnets            = [aws_subnet.public_1.id, aws_subnet.public_2.id]
  tags               = { Name = "alb-${var.region_name}" }
}

resource "aws_lb_target_group" "this" {
  name     = "tg-${var.region_name}"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.this.id
  target_type = "instance"

  health_check {
    path    = "/"
    matcher = "200"
  }
}

# HTTP Listener (Port 80)
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this.arn
  }
}

# HTTPS Listener (Port 443) - Uses the Certificate
resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.this.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-2016-08"
  certificate_arn   = data.aws_acm_certificate.cert.arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this.arn
  }
}

# -----------------------------------------------------------------------------
# 5. COMPUTE (Server with Cool User Data)
# -----------------------------------------------------------------------------
resource "aws_key_pair" "this" {
  key_name   = "deployer-key-${var.region_name}"
  public_key = var.public_key
}

resource "aws_instance" "web" {
  ami                    = data.aws_ami.latest_al2023.id
  instance_type          = "t3.micro"
  key_name               = aws_key_pair.this.key_name
  subnet_id              = aws_subnet.public_1.id
  vpc_security_group_ids = [aws_security_group.allow_all.id]

  # ---------------------------------------------------------------------------
  # COOL USER DATA SCRIPT START
  # ---------------------------------------------------------------------------
  user_data = <<-EOF
              #!/bin/bash
              dnf update -y
              dnf install -y nginx
              
              # Create a cool dark-mode landing page
              cat <<HTML > /usr/share/nginx/html/index.html
              <!DOCTYPE html>
              <html>
              <head>
                <style>
                  body { background-color: #1a1a1a; color: #ffffff; font-family: 'Courier New', monospace; text-align: center; margin-top: 50px; }
                  h1 { font-size: 50px; color: #00ff00; text-shadow: 2px 2px #000000; }
                  .region-box { border: 3px solid #00ff00; padding: 20px; display: inline-block; border-radius: 10px; background-color: #2a2a2a; }
                  img { margin-top: 30px; border-radius: 10px; border: 2px solid #ffffff; width: 400px; }
                  .footer { margin-top: 50px; color: #aaaaaa; font-size: 12px; }
                </style>
              </head>
              <body>
                <div class="region-box">
                  <p>You have landed in...</p>
                  <h1>📍 ${var.region_name}</h1>
                </div>
                
                <br>
                <img src="https://media.giphy.com/media/Q81NcsY6YxK7jxnr4v/giphy.gif" alt="Server GIF">
                
                <p>Traffic served via <b>AWS Global Accelerator</b></p>
                <div class="footer">Powered by Terraform & Coffee ☕</div>
              </body>
              </html>
              HTML

              systemctl start nginx
              systemctl enable nginx
              EOF
  # ---------------------------------------------------------------------------
  # COOL USER DATA SCRIPT END
  # ---------------------------------------------------------------------------

  tags = { Name = "web-server-${var.region_name}" }
}

resource "aws_lb_target_group_attachment" "web_attach" {
  target_group_arn = aws_lb_target_group.this.arn
  target_id        = aws_instance.web.id
  port             = 80
}