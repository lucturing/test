require 'rails_helper'

RSpec.describe RecurringItemStreams::Bills do
  let_it_be(:account) { create(:account) }
  let_it_be(:category) { account.team.categories.find_by(name: 'utilities') }

  let(:subject) { described_class.new(account: account) }

  before { Timecop.freeze('2023-05-01') }

  after { Timecop.return }

  describe '#items' do
    context 'with no matchers' do
      it 'returns an empty array' do
        expect(subject.items).to eq []
      end
    end

    context 'it returns an array of objects that match' do
      let!(:tx1) do
        create(
          :tran,
          account: account,
          direct_deposit: true,
          amount_in_cents: -326_74,
          name: 'Dominion Power',
          occurred_at: '2023-03-01',
          category: category,
          tp_id: 'abc123'
        )
      end
      let!(:tx2) do
        create(
          :tran,
          account: account,
          direct_deposit: true,
          amount_in_cents: -177_65,
          name: 'Dominion Power',
          occurred_at: '2023-04-01',
          category: category,
          tp_id: 'abc234'
        )
      end

      it 'returns a bill item' do
        Timecop.freeze('2023-04-01') do
          expect(subject.items).to eq(
            [
              OpenStruct.new(
                flow: 'bill',
                last_date: tx2.occurred_at.to_date,
                last_amount_in_cents: tx2.amount_in_cents.abs,
                merchant_name: 'Dominion Power',
                status: 'ACTIVE',
                first_date: tx1.occurred_at.to_date,
                description: tx2.description,
                category: category.name,
                is_active: true,
                average_amount_in_cents: 252_20,
                transaction_ids: [tx1.id, tx2.id],
                frequency: 'MONTHLY'
              )
            ]
          )
        end
      end
    end
  end

  describe '#decision' do
    let!(:tx1) do
      create(
        :tran,
        account: account,
        direct_deposit: true,
        amount_in_cents: 50_000,
        name: 'Dominion Power',
        occurred_at: '2023-03-01',
        category: category
      )
    end

    let(:expected) do
      {
        flow: 'bill',
        last_date: tx1.occurred_at.to_date,
        last_amount_in_cents: tx1.amount_in_cents,
        merchant_name: 'Dominion Power',
        status: 'ACTIVE',
        first_date: tx1.occurred_at.to_date,
        description: tx1.description,
        category: category.name,
        is_active: true,
        average_amount_in_cents: 50_000,
        transaction_ids: [tx1.id]
      }
    end

    context 'for a monthly matcher' do
      it 'returns a bill item' do
        expect_any_instance_of(
          RecurringItemStreams::BillQualifiers::Monthly
        ).to receive(:qualifies?).and_return true
        expect(subject.decision([tx1])).to eq(
          [OpenStruct.new(expected.merge(frequency: 'MONTHLY'))]
        )
      end
    end
  end
end
