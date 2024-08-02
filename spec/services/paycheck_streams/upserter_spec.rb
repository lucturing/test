require 'rails_helper'

RSpec.describe PaycheckStreams::Upserter do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  let(:incoming_ach_datum) { create :incoming_ach_datum, account: }
  subject { described_class.new(incoming_ach_datum:) }

  describe '#process' do
    it 'creates a new paycheck stream' do
      expect(subject.process).to have_attributes(
        account:,
        class: 'PaycheckStream',
        incoming_ach_data: [incoming_ach_data]
      )
    end
  end
end
