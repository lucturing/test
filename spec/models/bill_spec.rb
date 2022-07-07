# == Schema Information
#
# Table name: bills
#
#  id                              :bigint           not null, primary key
#  amount_basis                    :string
#  amount_in_cents                 :integer          not null
#  autopay                         :boolean          default(FALSE)
#  autopay_enabled_at              :datetime
#  cached_schedule                 :jsonb
#  day_one                         :integer          not null
#  day_two                         :integer
#  deleted_at                      :datetime
#  emoji                           :string           default("🦄"), not null
#  frequency                       :string           default("monthly"), not null
#  from_type                       :string
#  month_one                       :integer
#  month_two                       :integer
#  name                            :string           not null
#  notes                           :text
#  reserve_mode                    :string           default("smart"), not null
#  source_type                     :string
#  split_data                      :jsonb            not null
#  starts_on                       :date             not null
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#  account_id                      :integer          not null
#  counterparty_id                 :bigint
#  creator_id                      :integer          not null
#  deleter_id                      :integer
#  deprecated_bill_counterparty_id :integer
#  from_id                         :bigint
#  original_bill_id                :integer
#  source_id                       :integer
#
# Indexes
#
#  index_bills_on_account_id                 (account_id)
#  index_bills_on_autopay_enabled_at         (autopay_enabled_at)
#  index_bills_on_counterparty_id            (counterparty_id)
#  index_bills_on_deleted_at                 (deleted_at)
#  index_bills_on_from                       (from_type,from_id)
#  index_bills_on_source_id                  (source_id)
#  index_bills_on_source_type_and_source_id  (source_type,source_id)
#
require 'rails_helper'

RSpec.describe Bill, type: :model do
  context 'counterparty validation' do
    it 'does not validate when autopay is false' do
      expect(build(:bill, autopay: false)).to_not(
        validate_presence_of(:counterparty)
      )
    end

    it 'does validate when autopay is true' do
      expect(build(:bill, autopay: true)).to validate_presence_of(:counterparty)
    end
  end

  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:bill) do
    build(
      :bill,
      creator: user,
      account: account,
      frequency: 'monthly',
      day_one: 5,
      amount_in_cents: 12_345,
      starts_on: Date.current
    )
  end

  describe '#create_upcoming_payments' do
    before do
      # support Bill#schedule delegating to PaymentCreator for schedule
      allow(Bills::PaymentCreator).to receive(:new)
        .with(bill: bill)
        .and_call_original
    end

    it 'is called on create' do
      expect(bill).to receive(:create_upcoming_payments)
      bill.save
    end

    it 'triggers the payment creator' do
      creator = Bills::PaymentCreator.new(bill: bill)
      expect(creator).to receive(:process)
      expect(Bills::PaymentCreator).to receive(:new).with(
        bill: bill
      ).and_return creator
      bill.save
    end

    it 'regenerates a cached schedule on the bill' do
      expected = bill.schedule.map(&:to_s)

      expect { bill.save }.to(
        change { bill.cached_schedule }.from([]).to(expected)
      )
    end
  end
end
