require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Transactions do
  let(:account) { create(:account) }
  let(:admin) { create(:admin) }
  let(:context) { { current_admin: admin } }

  let!(:rel) do
    Relationship.create_couple(
      user: account.users.first,
      partner: account.users.last
    )
  end
  let(:user) { account.users.first }

  let!(:transaction) do
    create(:posted_tran, account: account, description: 'burgers')
  end
  let!(:transaction2) do
    create(:posted_tran, account: account, amount_in_cents: '1337')
  end
  let!(:transaction3) do
    create(:posted_tran, account: account, amount_in_cents: '1500')
  end

  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(id: transaction.id)
        ).to eq ::Tran.none
      end
    end

    context 'with an autenticated admin' do
      it 'expects an account id' do
        expected = {
          transactions:
            a_collection_containing_exactly(
              transaction3,
              transaction2,
              transaction
            ),
          page_count: 1,
          total_transactions: 3
        }

        expect(
          subject.resolve(account_id: account.id)
        ).to have_attributes expected
      end

      it 'returns an empty collection if the account doesnt exist' do
        expect(subject.resolve(account_id: 1337)).to eq OpenStruct.new(
             transactions: ::Tran.none,
             page_count: 0
           )
      end

      context 'search' do
        it 'returns transactions where name or description matches the search param' do
          expect(
            subject.resolve(account_id: account.id, search: 'burgers')
          ).to eq OpenStruct.new(
               transactions: [transaction],
               page_count: 1,
               total_transactions: 1
             )
        end

        it 'returns transactions that match the amount in cents passed as a search param' do
          expect(
            subject.resolve(account_id: account.id, search: '13.37')
          ).to eq OpenStruct.new(
               transactions: [transaction2],
               page_count: 1,
               total_transactions: 1
             )
        end
      end

      context 'query by multiple transaction ids' do
        it 'returns all transactions per transaction id' do
          response =
            subject.resolve(
              account_id: account.id,
              transaction_ids: [transaction, transaction2]
            )
          expect(response.page_count).to eq 1
          expect(response.transactions).to match_array(
            [transaction2, transaction]
          )
        end

        it 'allows querying by single transaction id' do
          expect(
            subject.resolve(
              account_id: account.id,
              transaction_ids: [transaction3]
            )
          ).to eq OpenStruct.new(transactions: [transaction3], page_count: 1)
        end
      end
    end
  end
end
