require 'rails_helper'

describe Mutations::SendDirectDeposit do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:resolve) { subject.resolve }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error' do
        response = resolve
        expect(response[:ok]).to eq false
        expect(response[:errors]).to eq [
             { path: %w[attributes currentUser], message: 'must be signed in' }
           ]
      end
    end
  end

  context 'with an authenticated user' do
    it 'returns an error if the user has no accounts' do
      account.account_team.destroy
      account.account_ownerships.destroy_all
      response = resolve
      expect(response[:ok]).to eq false
      expect(response[:errors]).to eq [
           { path: %w[attributes currentUser], message: 'has no accounts' }
         ]
    end

    it 'triggers the digest mailer' do
      allow(account).to receive(:account_number)
        .at_least(1)
        .times
        .and_return('0000000')
      allow(account).to receive(:routing_number)
        .at_least(1)
        .times
        .and_return('0000000')
      mail_obj = AccountMailer.direct_deposit(user: user, account: account)
      expect(mail_obj).to receive(:deliver)
      expect(AccountMailer).to receive(:direct_deposit).with(
        user: user,
        account: account
      ).and_return mail_obj
      resolve
    end
  end
end
