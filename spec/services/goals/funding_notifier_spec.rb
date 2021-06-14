require 'rails_helper'

RSpec.describe Goals::FundingNotifier do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:goal) do
    create(:goal, account: account, user_ids: account.user_ids, creator: user)
  end

  pending
end
