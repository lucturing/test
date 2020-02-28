require 'rails_helper'

describe Mutations::SendDirectDeposit do
  let(:user) { create(:user) }
  let(:account) { create(:account, user: user) }
  let(:ctx) { { current_user: user } }
  let(:subject) do
    described_class.new(
      object: nil,
      context: ctx,
      field: nil
    )
  end

  let(:resolve) do
    subject.resolve
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error' do
        response = resolve
        expect(response[:ok]).to eq false
        expect(response[:errors]).to eq [{
          path: ['attributes', 'currentUser'],
          message: 'must be signed in'
        }]
      end
    end
  end

  context 'with an authenticated user' do
    it 'returns an error if the user has no accounts' do
      account.destroy
      response = resolve
      expect(response[:ok]).to eq false
      expect(response[:errors]).to eq [{
        path: ['attributes', 'currentUser'],
        message: 'has no accounts'
      }]
    end
    it 'triggers the digest mailer' do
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