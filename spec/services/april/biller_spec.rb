require 'rails_helper'

RSpec.describe April::Biller do
  let_it_be(:account) { create(:account) }
  let_it_be(:tax_filing) do
    create(:tax_filing, user: account.users.first, year: Date.current.year - 1)
  end
  let_it_be(:fees_account) do
    create :internal_account, key: 'funding-book-mirror'
  end

  let(:biller) { described_class.new(tax_filing: tax_filing) }

  describe '#billable_account' do
    it 'returns the first joint account for a joint return' do
      tax_filing.update(filing_type: TaxFiling::JOINT_FILING_KEY)
      expect(biller.billable_account).to eq account
    end

    it 'returns the first individual account for a non-joint return' do
      account.update(account_type: 'individual')
      expect(biller.billable_account).to eq account
    end
  end

  describe '#process' do
    it 'returns false with errors if the filing isnt eligible' do
      expect(tax_filing).to receive(:successful?).and_return false
      expect(biller.process).to eq false
      expect(biller.errors).to eq(
        [{ field: 'tax_filing', error: 'is not eligible for billing' }]
      )
    end

    context 'when the filing is eligible' do
      before do
        expect(tax_filing).to receive(:successful?)
          .at_least(1)
          .times.and_return true
      end

      it 'calls the charger and processes' do
        charger =
          InternalAdjustments::ChargeCreator.new(
            source: tax_filing,
            billing_account: account
          )
        expect(charger).to receive(:process).and_call_original
        expect(InternalAdjustments::ChargeCreator).to receive(:new).with(
          source: tax_filing,
          billing_account: account,
          ikey: biller.ikey
        ).and_return charger
        expect_any_instance_of(InternalAdjustment).to receive(:process)
        biller.process
      end

      it 'stores an error log if the charger encounters errors' do
        create(
          :internal_adjustment,
          from: account,
          idempotency_key: biller.ikey,
          amount_in_cents: 1
        )
        expect { biller.process }.to change(ErrorLog, :count).by(1)
      end

      it 'creates an activity event if failed' do
        create(
          :internal_adjustment,
          from: account,
          idempotency_key: biller.ikey,
          amount_in_cents: 1
        )
        expect(ActivityEvent).to receive(:create)
          .with(
            user: tax_filing.user,
            event: 'taxes_plus_billing_failed',
            meta: {
              tax_filing_id: tax_filing.id,
              async: true
            }
          )
          .and_call_original
        expect { biller.process }.to change(ActivityEvent, :count).by(1)
      end
    end
  end

  describe '#ikey' do
    it 'returns the expected string' do
      expect(biller.ikey).to eq "taxes-#{tax_filing.id}-fee"
    end
  end
end
