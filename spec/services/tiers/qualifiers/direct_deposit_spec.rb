require 'rails_helper'

RSpec.describe Tiers::Qualifiers::DirectDeposit do
  let!(:qualified) { create(:account) }
  let!(:unqualified) { create(:account) }
  let!(:tx) do
    create(
      :tran,
      account: qualified,
      direct_deposit: true,
      amount_in_cents: 1200_00
    )
  end
  let!(:tx_2) do
    create(
      :tran,
      account: unqualified,
      direct_deposit: true,
      amount_in_cents: 400_00
    )
  end

  describe '#qualifies?' do
    it 'returns true if the account qualifies' do
      expect(
        described_class.new(obj: qualified, opts: { tran_id: tx.id }).qualifies?
      ).to eq true
    end

    it 'returns false if the account doesnt qualify' do
      expect(
        described_class.new(obj: unqualified, opts: { tran_id: tx_2.id })
          .qualifies?
      ).to eq false
    end

    it 'returns true when querying a specific range' do
      expect(
        described_class
          .new(obj: qualified, opts: { tran_id: tx.id })
          .qualifies?(range_start: 1.day.ago, range_end: 1.day.from_now)
      ).to eq true
    end
  end
end
