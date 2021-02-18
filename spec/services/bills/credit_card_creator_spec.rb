require 'rails_helper'

RSpec.describe Bills::CreditCardCreator do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }

  describe '#new' do
    pending
  end
end
