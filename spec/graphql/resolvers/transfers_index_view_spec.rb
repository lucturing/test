require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::TransfersIndexView do
  let(:account) { create(:account) }
  let(:user) { account.users.first.tap { |u| u.last_app_version = '4.4.5' } }
  let(:other_account) { create(:account, owners: [user]) }

  let(:cp) { create(:counterparty, creator_id: user.id) }
  let(:goal) do
    create(:goal, account: account, user_ids: account.user_ids, creator: user)
  end
  let!(:pending_xfer) do
    create(
      :transfer,
      from: cp,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      process_on: 1.week.from_now
    )
  end
  let!(:pending_book_xfer) do
    create(
      :transfer,
      from: account,
      to: goal,
      creator: user,
      amount_in_cents: 5_000,
      process_on: 4.days.from_now
    )
  end

  let!(:processing_xfer) do
    xfer =
      create(
        :transfer,
        from: cp,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        status: 'sent',
        process_on: 1.days.ago,
        processed_at: 1.day.ago
      )
    xfer.update(completion_estimate: 7.days.from_now)
    xfer
  end

  let!(:other_account_xfer) do
    xfer =
      create(
        :transfer,
        from: cp,
        to: other_account,
        creator: user,
        amount_in_cents: 10_000,
        status: 'sent',
        process_on: 1.days.ago,
        processed_at: 1.day.ago
      )
    xfer.update(completion_estimate: 7.days.from_now)
    xfer
  end

  let!(:almost_completed_xfer) do
    xfer =
      create(
        :transfer,
        from: cp,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        status: 'sent',
        transaction_appeared_at: nil,
        process_on: 4.days.ago,
        processed_at: 4.days.ago
      )
    xfer.update(completion_estimate: 2.days.from_now)
    xfer
  end

  let!(:canceled_xfer) do
    create(
      :transfer,
      from: cp,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      status: 'canceled',
      process_on: 1.day.ago,
      processed_at: 1.day.ago
    )
  end

  let!(:returned_xfer) do
    create(
      :transfer,
      from: cp,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      status: 'returned',
      completion_estimate: 1.day.ago,
      transaction_appeared_at: 1.day.ago,
      process_on: 1.day.ago,
      processed_at: 1.day.ago
    )
  end

  let!(:completed_xfer) do
    xfer =
      create(
        :transfer,
        from: cp,
        to: account,
        creator: user,
        amount_in_cents: 10_000,
        status: 'sent',
        transaction_appeared_at: Time.now.utc,
        process_on: 8.days.ago,
        processed_at: 8.days.ago
      )
    xfer.update(completion_estimate: 1.day.ago)
    xfer
  end

  let(:context) { { current_user: user, app_version: '4.4.5' } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to eq Transfer.none
      end
    end

    context 'with an authenticated user' do
      context 'using version 1' do
        it 'returns the expected transfers' do
          resolved = subject.resolve
          expected = [
            pending_xfer,
            pending_book_xfer,
            processing_xfer,
            almost_completed_xfer,
            canceled_xfer,
            returned_xfer,
            other_account_xfer
          ] # all except the completed success one
          expect(resolved).to match_array expected
        end
      end

      context 'using version 2' do
        it 'returns all current_and_future transfers for the user' do
          resolved = subject.resolve(filter: 'current_and_future', version: 2)
          expected = [pending_xfer, pending_book_xfer]
          expect(resolved).to match_array expected
        end

        it 'returns pending transfers for the user' do
          expected = [processing_xfer, almost_completed_xfer]
          resolved = subject.resolve(filter: 'pending', version: 2)
          expect(resolved).to match_array expected
        end

        it 'returns the transfer history for the user' do
          expected = [canceled_xfer, returned_xfer, completed_xfer]
          resolved = subject.resolve(filter: 'history', version: 2)
          expect(resolved).to match_array expected
        end

        context 'account ID is provided' do
          it 'returns filtered transfers' do
            expected = [other_account_xfer]
            resolved =
              subject.resolve(
                filter: 'pending',
                version: 2,
                account_id: other_account.id
              )
            expect(resolved).to match_array expected
          end
        end
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query transfersIndexView($filter: String, $version: Int) {
          transfersIndexView(filter: $filter, version: $version) {
            id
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
            amountInCents
            disbursements {
              id
              effects {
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
                  ... on BillReserve {
                    id
                  }
                }
              }
            }
          }
        }
      GRAPHQL

    let(:response) do
      query(
        query_string,
        variables: {
          version: 2,
          filter: 'current_and_future'
        },
        context: context
      )
    end

    it 'should return the expected response' do
      expected =
        [pending_xfer, pending_book_xfer].map do |xfer|
          {
            'id' => xfer.id.to_s,
            'from' => {
              'id' => xfer.from.id.to_s
            },
            'to' => {
              'id' => xfer.to.id.to_s
            },
            'amountInCents' => xfer.amount_in_cents,
            'disbursements' => xfer.disbursements.map do |disb|
              {
                'id' => disb.id.to_s,
                'effects' => disb.effects.map do |effect|
                  {
                    'to' => {
                      'id' => effect.to.id.to_s
                    }
                  }
                end
              }
            end
          }
        end

      expect(response.data['transfersIndexView']).to match_array expected
    end
  end
end
