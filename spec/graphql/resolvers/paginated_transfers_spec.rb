require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::PaginatedTransfers do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:cp) { create(:counterparty, creator_id: user.id) }

  let!(:xfer) do
    create(
      :transfer,
      from: cp,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      status: 'pending',
      processed_at: nil
    )
  end

  let!(:canceled_xfer) do
    create(
      :transfer,
      from: cp,
      to: account,
      creator: user,
      amount_in_cents: 12_000,
      processed_at: 1.days.ago,
      status: 'canceled'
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
            .resolve(
              obj_id: account.id,
              obj_type: 'Account',
              filter: 'scheduled'
            )
        ).to eq Transfer.none
      end
    end

    context 'with an authenticated user' do
      context 'scheduled' do
        it 'returns all scheduled transfers' do
          expect(
            subject.resolve(
              obj_id: account.id,
              obj_type: 'Account',
              filter: 'scheduled'
            )
          ).to eq [xfer]
        end
      end

      context 'in_progress' do
        it 'returns all in progress transfers' do
          xfer.update(
            processed_at: 1.minutes.ago,
            transaction_appeared_at: nil,
            status: ::Transfer::SENT_STATUS
          )
          expect(
            subject.resolve(
              obj_id: account.id,
              obj_type: 'Account',
              filter: 'in_progress'
            )
          ).to eq [xfer]
        end
      end

      context 'historical' do
        it 'returns all historical transfers' do
          xfer.update(
            status: 'sent',
            process_on: 1.month.ago,
            completion_estimate: 1.month.ago,
            processed_at: 1.days.ago,
            transaction_appeared_at: Time.current
          )
          expect(
            subject.resolve(
              obj_id: account.id,
              obj_type: 'Account',
              filter: 'historical'
            )
          ).to eq [canceled_xfer, xfer]
        end
      end
    end

    describe 'integration' do
      let(:query_string) { <<-GRAPHQL }
          query paginatedTransfers($objId: ID!, $objType: String!, $filter: TransferFilterType!) {
            paginatedTransfers(objId: $objId, objType: $objType, filter: $filter) {
              id
              creator {
                ... on User {
                  id
                }
              }
              from {
                ... on Account {
                  id
                }
                ... on Goal {
                  id
                }
                ... on Counterparty {
                  id
                }
              }
              to {
                ... on Account {
                  id
                }
                ... on Goal {
                  id
                }
                ... on Counterparty {
                  id
                }
              }
              frequency
              amountInCents
              eligibleForRetry
              billPayment {
                id
              }
            }
          }
        GRAPHQL

      let(:response) do
        query(
          query_string,
          variables: {
            obj_id: account.id,
            obj_type: 'Account',
            filter: 'scheduled'
          },
          context: context
        )
      end

      it 'should return the expected response' do
        expect(response.data['paginatedTransfers']).to(
          eq(
            [
              {
                'id' => xfer.id.to_s,
                'creator' => {
                  'id' => xfer.creator_id.to_s
                },
                'from' => {
                  'id' => xfer.from.id.to_s
                },
                'to' => {
                  'id' => xfer.to.id.to_s
                },
                'amountInCents' => xfer.amount_in_cents,
                'frequency' => 'onetime',
                'eligibleForRetry' => false,
                'billPayment' => nil
              }
            ]
          )
        )
      end
    end
  end
end
