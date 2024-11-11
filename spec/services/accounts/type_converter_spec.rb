require 'rails_helper'

RSpec.describe Accounts::TypeConverter do
  let!(:account) { create(:account, :individual, zeta_pay_eligible: true) }
  let(:subject) { described_class.new(account:, new_account_type: 'joint') }

  describe '#process' do
    it 'updates the account fields' do
      expect(account).to have_attributes(account_type: 'individual',
                                         zeta_pay_eligible: true)
      subject.process
      expect(account.reload).to have_attributes(account_type: 'joint',
                                                zeta_pay_eligible: false)
    end

    it 'triggers the TP updater' do
      expect(Accounts::UserDataUpdaterJob).to receive(:perform_later).with(id: account.id)
      subject.process
    end
  end
end
