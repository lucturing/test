require 'rails_helper'

RSpec.describe Activity::Accounts::AccountNotYetFunded do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:event) { ActivityEvent.new(user: user, event: 'account_not_yet_funded') }
  let(:subject) { described_class.new(activity_event: event) }

  pending
end
