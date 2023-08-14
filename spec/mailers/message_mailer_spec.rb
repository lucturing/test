require 'rails_helper'

RSpec.describe MessageMailer, type: :mailer do
  describe '#message_digest' do
    let(:user) { create :user, :with_partner, :with_account }
    let(:account) { user.accounts.first.reload }
    let(:user_comment) { create :comment, creator: user }
    let(:partner_comment) { create :comment, creator: user.onboarding_partner }
    let(:admin_comment) { create :comment, creator: create(:admin) }
    let(:digest) do
      create :message_digest,
             user: user,
             comment_ids: [
               user_comment.id,
               admin_comment.id,
               partner_comment.id
             ]
    end
    let(:mail) { described_class.message_digest(digest: digest) }
    let(:body) { Nokogiri.HTML(mail.body.encoded) }
    let(:paragraph_copy) do
      body.search('#body-content p').to_a.map(&:text).map(&:strip).join("\n")
    end

    it 'renders the headers' do
      expect(mail.subject).to eq(
        "New message from Zeta Concierge and #{user.onboarding_partner.first_name}"
      )
      expect(mail.to).to eq([user.email])
      expect(mail.from).to eq(['concierge@askzeta.com'])
    end

    it 'renders the copy' do
      expected = <<~BODY.chomp
      Zeta Concierge and #{user.onboarding_partner.first_name} sent you a handful of messages. Click below to read and respond.
      BODY
      expect(paragraph_copy.strip).to eq expected
    end
  end
end
