require 'rails_helper'

RSpec.describe Users::OpenIndividualAccount, :include_vault_client do
  let!(:user) { create :user, :with_profile }
  let(:account) { user.accounts.first }
  subject { described_class.new(user: user) }

  before { user.profile.update(ssn_token: 'tkn_a-real-token') }

  describe '#process' do
    context 'user has no person application yet' do
      it 'creates a new person app and submits it'
      it 'creates a new account app and submits it'

      it 'returns the account application' do
        expect(subject.process).to be a_kind_of(AccountApplication)
      end
    end
  end
end
