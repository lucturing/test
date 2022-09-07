require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::PaginatedTransfers do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:cp) { create(:counterparty, creator_id: user.id) }
  let(:goal) do
    create(:goal, account: account, user_ids: account.user_ids, creator: user)
  end

  let!(:xfer) do
    create(
      :transfer,
      from: cp,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      status: 'pending'
    )
  end

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(account_id: account.id, filter: 'scheduled')
        ).to eq Transfer.none
      end
    end

    context 'with an authenticated user' do
      context 'scheduled' do
        it 'returns all scheduled transfers' do
          xfer.update(processed_at: nil)
          expect(
            subject.resolve(account_id: account.id, filter: 'scheduled')
          ).to eq [xfer]
        end
      end
    end

    # describe 'integration' do
    #   let(:query_string) { <<-GRAPHQL }
    #       query transfers($includeAll: Boolean) {
    #         transfers(includeAll: $includeAll) {
    #           id
    #           creator {
    #             ... on User {
    #               id
    #             }
    #           }
    #           from {
    #             ... on Account {
    #               id
    #             }
    #             ... on Goal {
    #               id
    #             }
    #             ... on Counterparty {
    #               id
    #             }
    #           }
    #           to {
    #             ... on Account {
    #               id
    #             }
    #             ... on Goal {
    #               id
    #             }
    #             ... on Counterparty {
    #               id
    #             }
    #           }
    #           frequency
    #           amountInCents
    #           eligibleForRetry
    #           billPayment {
    #             id
    #           }
    #         }
    #       }
    #     GRAPHQL

    #   let(:response) do
    #     query(query_string, variables: { include_all: true }, context: context)
    #   end

    #   it 'should return the expected response' do
    #     expect(response.data['transfers']).to(
    #       match_array(
    #         [
    #           {
    #             'id' => xfer.id.to_s,
    #             'creator' => {
    #               'id' => xfer.creator_id.to_s
    #             },
    #             'from' => {
    #               'id' => xfer.from.id.to_s
    #             },
    #             'to' => {
    #               'id' => xfer.to.id.to_s
    #             },
    #             'frequency' => 'monthly',
    #             'amountInCents' => xfer.amount_in_cents,
    #             'eligibleForRetry' => false,
    #             'billPayment' => {
    #               'id' => xfer.source_id.to_s
    #             }
    #           },
    #           {
    #             'id' => book_xfer.id.to_s,
    #             'creator' => {
    #               'id' => xfer.creator_id.to_s
    #             },
    #             'from' => {
    #               'id' => book_xfer.from.id.to_s
    #             },
    #             'to' => {
    #               'id' => book_xfer.to.id.to_s
    #             },
    #             'frequency' => 'onetime',
    #             'amountInCents' => book_xfer.amount_in_cents,
    #             'eligibleForRetry' => false,
    #             'billPayment' => nil
    #           }
    #         ]
    #       )
    #     )
    #   end
    # end
  end
end
