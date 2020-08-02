require 'rails_helper'

RSpec.describe Goals::FundingNotifier do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:goal) { create(:goal, user_ids: account.user_ids, creator: user) }

  pending
end
