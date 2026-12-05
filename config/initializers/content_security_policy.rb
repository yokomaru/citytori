# Be sure to restart your server when you modify this file.

# Define an application-wide content security policy.
# See the Securing Rails Applications Guide for more information:
# https://guides.rubyonrails.org/security.html#content-security-policy-header

Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.script_src :self
    policy.style_src :self, "https://fonts.googleapis.com", "https://cdn.jsdelivr.net", "https://unpkg.com"
    policy.font_src :self, "https://fonts.gstatic.com", "https://cdn.jsdelivr.net"

    img_sources = [ :self, :blob, :data, "https://*.tile.openstreetmap.org" ]
    if Rails.env.production?
      img_sources << Rails.application.credentials.dig(:cloudflare, :r2, :endpoint)
    end
    policy.img_src(*img_sources)

    policy.connect_src :self
    policy.object_src :none
    policy.base_uri :self
    policy.frame_ancestors :none
  end

  config.content_security_policy_nonce_generator = ->(_request) { SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[script-src style-src]
  config.content_security_policy_report_only = true
end
