require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::AffirmStatus, :include_vault_client do
  let(:user) { create :user }
  let(:ctx) { { current_user: user } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'user is not logged in' do
      let(:ctx) { {} }
      it 'returns nil' do
        expect(subject.resolve).to eq nil
      end
    end

    context 'user has no existing opt-in' do
      it 'returns the pre-consent state' do
        expect(subject.resolve).to have_attributes(
          opted_in_at: nil,
          opted_out_at: nil,
          state: Affirm::Status::NEEDS_CREATION,
          account_creation_url: nil,
          calls_to_action: []
        )
      end
    end

    context 'user has opted-in' do
      let(:nowish) { Time.current.beginning_of_minute }
      let!(:opt_in) do
        create :data_sharing_opt_in,
               opted_in_at: nowish,
               user: user,
               integration_metadata: {
                 account_creation_url: 'http://open.account.plz'
               },
               partner: :affirm
      end

      it 'returns the most recent state' do
        expect(subject.resolve).to have_attributes(
          opted_in_at: nowish,
          opted_out_at: nil,
          state: Affirm::Status::NEEDS_CREATION,
          account_creation_url: 'http://open.account.plz',
          calls_to_action: opt_in.reload.calls_to_action
        )
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query affirmStatus($forceRefresh: Boolean) {
        affirmStatus(forceRefresh: $forceRefresh) {
          optedInAt
          optedOutAt
          state
          activeCard {
            utcExpiry
            amount
          }
          prequalifiedAmount
          accountCreationUrl
          callsToAction {
            title
            actionUrl
          }
        }
      }
    GRAPHQL

    let(:response) do
      query(query_string, variables: { force_refresh: false }, context: ctx)
    end

    it 'should return the expected response' do
      expect(response.data['affirmStatus']).to eq(
        'optedInAt' => nil,
        'optedOutAt' => nil,
        'state' => Affirm::Status::NEEDS_CREATION,
        'activeCard' => nil,
        'prequalifiedAmount' => nil,
        'accountCreationUrl' => nil,
        'callsToAction' => []
      )
    end
  end
end
