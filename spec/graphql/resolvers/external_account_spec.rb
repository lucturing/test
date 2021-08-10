require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::ExternalAccount do
  let!(:user) { create(:user, :with_partner, :with_account) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:account) { user.main_account }
  let(:due_date) { 1.week.from_now.to_date }
  let!(:external_account) do
    create(
      :external_account,
      account: account,
      creator: user,
      name: 'Card of Power',
      balance_in_cents: 10_000,
      next_payment_due_date: due_date
    )
  end
  let!(:partner_external_account) do
    create(
      :external_account,
      account: account,
      creator: user.partner,
      name: 'Card of Greater Power',
      balance_in_cents: 100_000,
      next_payment_due_date: due_date
    )
  end

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns zilch' do
      expect(subject.resolve(id: external_account.id)).to be nil
    end
  end

  context 'with an authenticated user' do
    it 'returns requested external_account for the current user' do
      expect(subject.resolve(id: external_account.id)).to eq external_account
    end

    it 'returns requested external_account for the current users partner' do
      expect(
        subject.resolve(id: partner_external_account.id)
      ).to eq partner_external_account
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query externalAccount($id: ID!) {
          externalAccount(id: $id) {
            id
            name
            accountType
            balanceInCents
          }
        }
      GRAPHQL

    let(:response) do
      query(query_string, variables: { id: external_account.id }, context: ctx)
    end

    it 'should return the expected response' do
      cp = response.data['externalAccount']
      expect(cp).to eq(
        'id' => external_account.id.to_s,
        'name' => external_account.name,
        'accountType' => external_account.account_type,
        'balanceInCents' => external_account.balance_in_cents
      )
    end
  end
end
