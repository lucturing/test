require 'rails_helper'

RSpec.describe Limits::Creator do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
end
