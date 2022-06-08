require 'rails_helper'

RSpec.describe Accounts::InterestPayout do
  let(:account) { create(:account) }
  let!(:internal_account) { create(:internal_account) }

  let(:subject) { described_class.new(account: account, amount_in_cents: 100) }

  describe '#new' do
    it 'requires the account and amount' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
      expect(subject.ia.creator).to eq Admin.system_account
    end
  end

  describe '#process' do
    it 'doesnt create an adjustment and records an error if the internal account isnt configured' do
      InternalAccount.destroy_all
      expect { subject.process }.to raise_error(Accounts::InterestPayoutError)
      expect(subject.errors).to eq [
           {
             field: 'from',
             error: 'Zeta operational account is not configured'
           }
         ]
    end

    it 'doesnt create an adjustment and records an error if amount is invalid' do
      subject = described_class.new(account: account, amount_in_cents: -100)
      expect { subject.process }.to raise_error(Accounts::InterestPayoutError)
      expect(subject.errors).to eq [
           { field: 'amount_in_cents', error: 'Amount is invalid' }
         ]
    end

    it 'saves an adjustment with the expected attributes',
       :include_vault_client do
      expect { subject.process }.to change(InternalAdjustment, :count).by(1)
      expect(subject.ia).to have_attributes(
        source: account,
        from: internal_account,
        to: account,
        amount_in_cents: 100,
        creator: Admin.system_account,
        code: 'interest_disbursement',
        idempotency_key:
          "interest_disbursement-Account-#{account.id}-#{1.month.ago.month}-#{1.month.ago.year}"
      )
    end
  end
end
