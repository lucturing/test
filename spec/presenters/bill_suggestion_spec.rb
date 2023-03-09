require 'rails_helper'

RSpec.describe BillSuggestion do
  let_it_be(:cp) { create(:counterparty, creator: create(:user)) }
  let(:item) do
    RecurringItemStream.new(
      merchant_name: 'HighTown Medical Marijuana',
      last_amount_in_cents: 9999,
      average_amount_in_cents: 5680,
      description: 'The best bud in Alaska',
      frequency: 'MONTHLY',
      last_date: 1.week.ago.to_date
    )
  end

  let(:subject) { BillSuggestion.new(plaid_recurring_stream: item) }

  describe '#category' do
    it 'returns the expected cateogry' do
      expect(subject.category).to eq 'custom'
    end
  end

  describe '#amount_in_cents' do
    it 'returns the last amount' do
      expect(subject.amount_in_cents).to eq item.last_amount_in_cents
    end

    it 'returns the avg amount if last amount is nil' do
      item.last_amount_in_cents = nil
      expect(subject.amount_in_cents).to eq item.average_amount_in_cents
    end
  end

  describe '#name' do
    it 'returns the merchant name first' do
      expect(subject.name).to eq item.merchant_name
    end

    it 'returns the description if the merchant name is empty' do
      item.merchant_name = nil
      expect(subject.name).to eq item.description
    end
  end

  describe '#starts_on' do
    context 'for a monthly item in the past' do
      it 'returns the expected date' do
        expect(subject.starts_on).to eq(item.last_date + 1.month)
      end
    end

    context 'for a weekly item in the past' do
      before { item.frequency = 'WEEKLY' }

      it 'returns the expected date' do
        expect(subject.starts_on).to eq(item.last_date + 1.week)
      end
    end

    context 'for a biweekly item in the past' do
      before { item.frequency = 'BIWEEKLY' }

      it 'returns the expected date' do
        expect(subject.starts_on).to eq(item.last_date + 2.weeks)
      end
    end

    context 'for a semi_monthly item in the past' do
      before { item.frequency = 'SEMI_MONTHLY' }

      it 'returns the expected date' do
        expect(subject.starts_on).to eq(item.last_date + 1.month)
      end
    end

    context 'for a annual item in the past' do
      before { item.frequency = 'ANNUALLY' }

      it 'returns the expected date' do
        expect(subject.starts_on).to eq(item.last_date + 1.year)
      end
    end
  end

  describe '#last_date' do
    it 'uses the last date from the item' do
      expect(subject.last_date).to eq item.last_date
    end

    it 'returns tomorrow if last date isnt specified' do
      item.last_date = nil
      expect(subject.last_date).to eq 1.day.from_now.to_date
    end
  end

  describe '#day_one' do
    it 'returns the day number of the starts on' do
      expect(subject.day_one).to eq subject.starts_on.day
    end
  end

  describe '#month_one' do
    it 'returns the month number of the starts on' do
      expect(subject.month_one).to eq subject.starts_on.month
    end
  end

  describe 'for a semi monthly bill' do
    before { item.frequency = 'SEMI_MONTHLY' }

    describe '#second_starts_on' do
      it 'returns the expected date' do
        expect(subject.second_starts_on).to eq(subject.starts_on + 2.weeks)
      end
    end

    describe '#day_two' do
      it 'returns the day number of the second starts on' do
        expect(subject.month_two).to eq subject.second_starts_on.month
      end
    end

    describe '#month_two' do
      it 'returns the month number of the second starts on' do
        expect(subject.month_two).to eq subject.second_starts_on.month
      end
    end
  end
end
