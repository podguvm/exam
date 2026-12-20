# Existing public hosted zone (domain already lives in Route53)
data "aws_route53_zone" "app" {
  name         = var.hosted_zone_name
  private_zone = false
}

# Alias A-record: todo.podguvm.pp.ua -> ALB
resource "aws_route53_record" "app" {
  zone_id = data.aws_route53_zone.app.zone_id
  name    = "${var.app_subdomain}.${var.hosted_zone_name}"
  type    = "A"

  alias {
    name                   = aws_lb.app.dns_name
    zone_id                = aws_lb.app.zone_id
    evaluate_target_health = true
  }
}
