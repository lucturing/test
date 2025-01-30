require 'rails_helper'

RSpec.describe FTE::Names do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  subject { described_class }

  describe '#bill_automation_setup' do
    it 'does something' do
      expect(subject.bill_automation_setup(account.id)).to eq "billReserveAutomationSetup.#{account.id}"
    end
  end
end
