require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::BillHistory do
  let_it_be(:account) { create(:account) }
  let_it_be(:user) { account.users.first }
  let_it_be(:pardner) { account.users.last }
  let_it_be(:bill, reload: true) do
    create :bill, creator: user, account: account
  end
  let(:ctx) { { current_user: user } }

  let_it_be(:skipped_payment) do
    create :bill_payment, :skipped, due_date: 2.days.ago, bill: bill
  end
  let_it_be(:paid_payment, reload: true) do
    create :bill_payment,
           :paid,
           transaction_appeared_at: 4.days.ago,
           due_date: 4.days.ago,
           bill: bill
  end
  let_it_be(:paid_tx, reload: true) do
    paid_payment
      .trans
      .first
      .tap do |tx|
        tx.update!(owner: pardner, category: create(:category, name: 'apples'))
      end
  end

  before do
    # give one user an avatar
    user.profile.update(avatar: create(:asset, key: 'something.png'))
  end

  describe '#resolve' do
    let(:params) { { bill_id: bill.id } }
    subject { described_class.new(object: nil, field: nil, context: ctx) }
    let(:result) { subject.resolve(**params) }

    context 'no signed in user' do
      let(:ctx) { {} }
      it 'returns nuffin' do
        expect(result).to be nil
      end
    end

    context 'user signed in' do
      it 'returns the first page of results by default' do
        expect(result).to have_attributes(
          page: 1,
          per_page: 3,
          items:
            a_collection_containing_exactly(
              BillHistoryItem.find_by(tran_id: paid_tx.id),
              BillHistoryItem.find_by(bill_payment_id: skipped_payment.id)
            )
        )
      end

      context 'nothing in the history' do
        let(:params) do
          { bill_id: create(:bill, creator: user, account: account).id }
        end

        it 'returns an empty collection' do
          expect(result.items).to eq []
        end
      end

      context 'skipped bill payment & transaction in future' do
        let!(:future_skipped_payment) do
          skipped_payment.tap { |p| p.update(due_date: 3.days.from_now) }
        end
        let!(:paid_tx) do
          paid_payment
            .trans
            .first
            .tap { |tx| tx.update!(occurred_at: 2.days.from_now) }
        end

        it 'does not show skipped future bill payment, but does show skipped future transaction' do
          expect(result.items).to contain_exactly(
            BillHistoryItem.find_by(tran_id: paid_tx.id)
          )
        end
      end

      context 'pagination' do
        let!(:old_paid) do
          3.times.map do |n|
            create :bill_payment,
                   :paid,
                   due_date: (n + 1).weeks.ago,
                   transaction_appeared_at: (n + 1).weeks.ago,
                   bill: bill
          end
        end
        let!(:old_skipped) do
          3.times.map do |n|
            create :bill_payment,
                   :skipped,
                   due_date: (n + 1).weeks.ago - 1.day,
                   bill: bill
          end
        end

        it 'can be paginated' do
          page_1 = subject.resolve(bill_id: bill.id, page: 1, per_page: 4)
          expect(page_1).to have_attributes(page: 1, per_page: 4, total: 8)
          expect(page_1.items).to contain_exactly(
            BillHistoryItem.find_by(tran_id: paid_tx.id),
            BillHistoryItem.find_by(bill_payment_id: skipped_payment.id),
            BillHistoryItem.find_by(tran_id: old_paid.first.trans.first.id),
            BillHistoryItem.find_by(bill_payment_id: old_skipped.first.id)
          )

          page_2 = subject.resolve(bill_id: bill.id, page: 2, per_page: 4)
          expect(page_2).to have_attributes(page: 2, per_page: 4, total: 8)

          expect(page_2.items).to contain_exactly(
            BillHistoryItem.find_by(tran_id: old_paid.second.trans.first.id),
            BillHistoryItem.find_by(bill_payment_id: old_skipped.second.id),
            BillHistoryItem.find_by(tran_id: old_paid.third.trans.first.id),
            BillHistoryItem.find_by(bill_payment_id: old_skipped.third.id)
          )

          expect(
            subject.resolve(bill_id: bill.id, page: 3, per_page: 4)
          ).to have_attributes(page: 3, per_page: 4, total: 8, items: [])
        end
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query billHistory($billId: ID!, $page: Int, $perPage: Int) {
          billHistory(billId: $billId, page: $page, perPage: $perPage) {
            page
            perPage
            total
            items {
              id
              itemType
              name
              date
              status
              amountInCents
              ownerAvatarUrl
              category {
                hashtag
              }
              ownership
            }
          }
        }
      GRAPHQL

    context 'account type' do
      let(:response) do
        query(query_string, variables: { bill_id: bill.id }, context: ctx)
      end

      it 'should return the expected response' do
        expect(response.data['billHistory']).to match(
          'page' => 1,
          'perPage' => 3,
          'total' => 2,
          'items' => [
            {
              'id' => skipped_payment.id.to_s,
              'itemType' => 'bill_payment',
              'name' => bill.name,
              'date' => skipped_payment.due_date.iso8601,
              'status' => 'skipped',
              'amountInCents' => skipped_payment.amount_in_cents,
              'ownerAvatarUrl' => a_string_matching('resize:fit:120:120'),
              'category' => nil,
              'ownership' => 'personal'
            },
            {
              'id' => paid_tx.id.to_s,
              'itemType' => 'transaction',
              'name' => paid_tx.name,
              'date' => paid_tx.occurred_at.to_date.iso8601,
              'status' => 'posted',
              'amountInCents' => paid_tx.amount_in_cents,
              'ownerAvatarUrl' => nil,
              'category' => {
                'hashtag' => '#Apples'
              },
              'ownership' => 'partner'
            }
          ]
        )
      end
    end
  end
end
