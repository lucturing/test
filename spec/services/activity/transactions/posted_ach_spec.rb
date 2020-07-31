require 'rails_helper'

RSpec.describe Activity::Transactions::PostedAch do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let(:transaction) do
    create(:tran, account: account, amount_in_cents: 123, name: 'Bojangles')
  end
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'new_transaction',
      meta: { id: transaction.id, owner: 'me' }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  pending
end
