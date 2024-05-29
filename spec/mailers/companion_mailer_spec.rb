require 'rails_helper'

RSpec.describe CompanionMailer, type: :mailer do
  let(:account) { create :account }
  let(:user) { account.users.first }
  let(:companion) { create :companion, host_user: user, account: account }

  let(:body) { Nokogiri.HTML(mail.body.encoded) }
  let(:paragraphs) do
    body.search('#body-content p').to_a.map(&:text).map(&:strip).join("\n")
  end
  let!(:referral) { create(:referral_link, owner: user) }

  describe '#companion_added' do
    let(:mail) do
      described_class.companion_added(
        user: user,
        account_id: account.id,
        companion: companion
      )
    end

    it 'renders the headers' do
      expect(mail).to have_attributes(
        subject: 'New Companion added to your Zeta Account',
        to: [user.email],
        from: ['concierge@askzeta.com']
      )
    end

    it 'renders the body' do
      expected = <<~BODY.chomp
        #{companion.first_name} was invited to your #{account.team.name} account. You can view them from your account settings.
        Have questions about this invite? Reach out to your Concierge in-app.
        Cheers,Your Zeta Concierge
        Please do not reply to this email with your personal information
        P.S. Want to share the love and earn extra cash? Give $25 and get $25 when you refer someone. Your unique referral link is #{user.referral_share_link}. See terms and conditions here.
      BODY
      expect(paragraphs).to eq expected
    end

    it 'contains a link to the account settings' do
      expect(body).to contain_link(
        path: "manage_account?id=#{account.id}",
        title: 'View member'
      )
    end
  end
end
