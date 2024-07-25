require 'rails_helper'

RSpec.describe InternalAdjustments::CreditCreator do
  let(:account) { create(:account) }
  let!(:internal_account) { create(:internal_account) }

  describe '#process' do
    context 'no source' do
      let(:subject) do
        described_class.new(
          to_account: account,
          amount_in_cents: 10_00,
          reason: 'test'
        )
      end

      it 'creates the expected adjustment' do
        expect(subject.process).to have_attributes(
          class: InternalAdjustment,
          amount_in_cents: 10_00,
          reason: 'test',
          from: internal_account,
          to: account,
          code: 'other'
        )
        expect(subject.errors).to be_empty
      end
    end

    context 'source is trace ATM event' do
      let(:trace) { create(:trace, atm_transaction: true) }
      let(:subject) do
        described_class.new(
          source: trace,
          to_account: account
        )
      end

      it 'creates the expected adjustment' do
        ia = subject.process
        expect(ia).to have_attributes(
          class: InternalAdjustment,
          amount_in_cents: 1_00,
          reason: nil,
          from: internal_account,
          to: account,
          code: Fee::ATM_FEE_CREDIT_KEY
        )
        expect(subject.errors).to be_empty
      end
    end
  end
end
