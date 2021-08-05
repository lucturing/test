require 'rails_helper'

RSpec.describe Counterparties::TpEnroller do
  let(:counterparty) do
    create(
      :counterparty,
      creator: create(:user),
      plaid_access_token: '1234',
      linked: true
    )
  end
  let(:ach_data) { ach_data = { 'account' => '1234', 'routing' => '4321' } }
  let(:subject) do
    described_class.new(counterparty: counterparty, ach_data: ach_data)
  end
end
