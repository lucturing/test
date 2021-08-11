require 'rails_helper'

RSpec.describe PaysomeoneMailer, type: :mailer do
  describe 'digest' do
    let(:user) { create :user, :with_account }
    let(:digest) { create :payment_digest, user: user }
    let(:concierge_email) { 'Zeta Concierge <no-reply@askzeta.com>' }
    let(:mail) { described_class.digest(digest: digest) }

    context 'with one payment' do
      let!(:bill_payment) do
        create :bill_payment,
               payment_digests: [digest],
               account: user.main_account,
               creator: user
      end

      it 'renders the headers' do
        expect(mail.subject).to eq('Your payment is on the way')
        expect(mail.to).to eq([user.delivery_email])
        expect(mail.from).to eq([concierge_email])
      end
    end
  end
end
