require 'rails_helper'

RSpec.describe Paychecks::Suggestor do
  let(:account) { create(:account) }
  let(:frequency) { 'monthly' }
  let!(:bill) do
    create(
      :bill,
      account: account,
      creator: account.users.first,
      starts_on: Date.current,
      day_one: 1,
      day_two: 15,
      amount_in_cents: 100_00,
      frequency: frequency,
      reserve_mode: 'manual'
    )
  end
  let(:paycheck_frequency) { 'weekly' }
  let(:subject) do
    described_class.new(account: account, frequency: paycheck_frequency)
  end

  describe '#suggestions' do
    context 'for a weekly paycheck' do
      let(:paycheck_frequency) { 'weekly' }

      context 'and a weekly bill' do
        let(:frequency) { 'weekly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [OpenStruct.new(to: bill.bill_reserve, amount_in_cents: 100_00)]
          )
        end
      end

      context 'and a every_other_week bill' do
        let(:frequency) { 'every_other_week' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [OpenStruct.new(to: bill.bill_reserve, amount_in_cents: 50_00)]
          )
        end
      end

      context 'and a semi_monthly bill' do
        let(:frequency) { 'semi_monthly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [OpenStruct.new(to: bill.bill_reserve, amount_in_cents: 50_00)]
          )
        end
      end

      context 'and a monthly bill' do
        let(:frequency) { 'monthly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [OpenStruct.new(to: bill.bill_reserve, amount_in_cents: 25_00)]
          )
        end
      end
    end

    context 'for a every_other_week paycheck' do
      let(:paycheck_frequency) { 'every_other_week' }
      context 'and a weekly bill' do
        let(:frequency) { 'weekly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [OpenStruct.new(to: bill.bill_reserve, amount_in_cents: 200_00)]
          )
        end
      end

      context 'and a every_other_week bill' do
        let(:frequency) { 'every_other_week' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [OpenStruct.new(to: bill.bill_reserve, amount_in_cents: 100_00)]
          )
        end
      end

      context 'and a semi_monthly bill' do
        let(:frequency) { 'semi_monthly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [OpenStruct.new(to: bill.bill_reserve, amount_in_cents: 50_00)]
          )
        end
      end

      context 'and a monthly bill' do
        let(:frequency) { 'monthly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [OpenStruct.new(to: bill.bill_reserve, amount_in_cents: 50_00)]
          )
        end
      end
    end

    context 'for a semi_monthly paycheck' do
      let(:paycheck_frequency) { 'semi_monthly' }
      context 'and a weekly bill' do
        let(:frequency) { 'weekly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [OpenStruct.new(to: bill.bill_reserve, amount_in_cents: 250_00)]
          )
        end
      end

      context 'and a every_other_week bill' do
        let(:frequency) { 'every_other_week' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [OpenStruct.new(to: bill.bill_reserve, amount_in_cents: 149_26)]
          )
        end
      end

      context 'and a semi_monthly bill' do
        let(:frequency) { 'semi_monthly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [OpenStruct.new(to: bill.bill_reserve, amount_in_cents: 100_00)]
          )
        end
      end

      context 'and a monthly bill' do
        let(:frequency) { 'monthly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [OpenStruct.new(to: bill.bill_reserve, amount_in_cents: 50_00)]
          )
        end
      end
    end

    context 'for a monthly paycheck' do
      let(:paycheck_frequency) { 'monthly' }
      context 'and a weekly bill' do
        let(:frequency) { 'weekly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [OpenStruct.new(to: bill.bill_reserve, amount_in_cents: 500_00)]
          )
        end
      end

      context 'and a every_other_week bill' do
        let(:frequency) { 'every_other_week' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [OpenStruct.new(to: bill.bill_reserve, amount_in_cents: 303_04)]
          )
        end
      end

      context 'and a semi_monthly bill' do
        let(:frequency) { 'semi_monthly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [OpenStruct.new(to: bill.bill_reserve, amount_in_cents: 200_00)]
          )
        end
      end

      context 'and a monthly bill' do
        let(:frequency) { 'monthly' }

        it 'suggests the bill' do
          expect(subject.suggestions).to eq(
            [OpenStruct.new(to: bill.bill_reserve, amount_in_cents: 100_00)]
          )
        end
      end
    end
  end
end
