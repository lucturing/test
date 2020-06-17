require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Transactions do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:pending) { create(:pending_tran, account: account) }
  let!(:posted) { create(:posted_tran, account: account) }
  let!(:other_user_account) { create(:account) }
  let!(:other_user) { other_user_account.users.first }
  let!(:other_posted) { create(:posted_tran, account: other_user_account) }

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe 'integration' do
    let(:query_type) { 'transactions' }
    let(:query_string) do
      <<-GRAPHQL
        query transactions {
          transactions {
            id
            account {
              id
            }
            amountInCents
            activityType
            occurredAt
            comments {
              body
            }
            name
            description
            pending
          }
        }
      GRAPHQL
    end

    context 'transaction type' do
      let(:response) { query(query_string, variables: {}, context: context) }

      it 'should return the expected response' do
        expect(response.data['transactions']).to match_array [
                      TypeMutators::Tran.present(pending),
                      TypeMutators::Tran.present(posted)
                    ]
      end
    end
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
            .count
        ).to eq 0
      end
    end

    context 'with an authenticated user' do
      it 'returns all transactions a user has' do
        expect(subject.resolve.pluck(:id)).to eq [posted.id, pending.id]
      end

      it 'returns all pending transactions a user has when specified' do
        expect(subject.resolve(status: 'pending').pluck(:id)).to eq [pending.id]
      end

      it 'returns all posted transactions a user has when specified' do
        expect(subject.resolve(status: 'posted').pluck(:id)).to eq [posted.id]
      end

      context 'with several days of transactions' do
        before do
          @one_week_ago =
            Timecop.freeze(1.week.ago) do
              create(:posted_tran, account: account)
            end
          @two_weeks_ago =
            Timecop.freeze(2.weeks.ago) do
              create(:posted_tran, account: account)
            end
        end

        it 'returns all expected transactions when date range matches' do
          transactions = subject.resolve(from: 1.month.ago.strftime('%Y-%m-%d'))
          expect(transactions.pluck(:id)).to match_array [
                        pending.id,
                        posted.id,
                        @one_week_ago.id,
                        @two_weeks_ago.id
                      ]
        end

        it 'returns specific transactions in a date from-based date range' do
          transactions = subject.resolve(from: 1.week.ago.strftime('%Y-%m-%d'))
          expect(transactions.pluck(:id)).to match_array [
                        pending.id,
                        posted.id,
                        @one_week_ago.id
                      ]
        end

        it 'returns a specific set of transaction in a from and to based range' do
          transactions =
            subject.resolve(
              from: 1.month.ago.strftime('%Y-%m-%d'),
              to: 1.week.ago.strftime('%Y-%m-%d')
            )
          expect(transactions.pluck(:id)).to match_array [
                        @one_week_ago.id,
                        @two_weeks_ago.id
                      ]
        end
      end
    end
  end
end
