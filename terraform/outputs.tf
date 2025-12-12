output "global_anycast_ips" {
  description = "The static IPs that route to all 3 regions"
  value       = aws_globalaccelerator_accelerator.example.ip_sets[0].ip_addresses
}

output "regional_alb_dns" {
  value = {
    virginia = module.virginia_stack.alb_dns_name
    mumbai   = module.mumbai_stack.alb_dns_name
    ireland  = module.ireland_stack.alb_dns_name
  }
}

output "global_accelerator_dns_name" {
  description = "The DNS name of the Global Accelerator"
  value       = aws_globalaccelerator_accelerator.example.dns_name
}