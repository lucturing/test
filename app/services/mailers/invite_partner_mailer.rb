require 'erb'

module Mailers
  class InvitePartnerMailer < GenericMailer
    TEMPLATE = 'generic-container-v1'

    attr_accessor :invitation, :sender

    def initialize(invitation:)
      @invitation = invitation
      @sender = invitation.sender
    end

    def deliver
      message_data = {
        tags: ['invite-partner', ENV['SERVER_ENV']],
        from_name: "#{sender.first_name} via Zeta",
        to: [{
          name: sender.pending_partner_first_name,
          email: invitation.email
        }],
        subject: "#{sender.pending_partner_first_name}, I signed us up for Zeta!",
        global_merge_vars: [
          {
            name: 'response_content',
            content: content
          }
        ]
      }

      deliver_template(template_name: TEMPLATE, data: message_data)
      invitation.update(delivered_at: Time.now.utc)
    end

    def content
      @content_lines = content_lines
      @preview_text = preview_text
      @footer_content = footer_content
      @cta_text = cta_text
      @cta_link = cta_link

      ERB.new(file_content_for("mailers/base/index")).result(binding)
    end

    def content_lines
      [
        invitation.body.gsub("\r\n", "<br>").gsub("\n", "<br>"),
        "<h3>CLAIM YOUR INVITE</h3>",
        "<hr />",
        "Here's how Zeta helps you master your money together:",
        "<ul>
          <li>You can see all your bank accounts and balances in one place</li>
          <li>You get weekly and monthly spending updates via email</li>
          <li>You can split expenses or ask each questions about specific transactions</li>
        </ul>",
        "Signing up takes less than 5 minutes. See you on the other side!",
        "<em>The Zeta Team</em>"
      ]
    end

    def preview_text
      "Claim your invite from #{sender.first_name || 'your partner'}!"
    end

    def footer_content
      ""
    end

    def cta_text
      "CLAIM YOUR INVITE"
    end

    def cta_link
      invitation_claim_url(invitation.claim_token)
    end
  end
end
