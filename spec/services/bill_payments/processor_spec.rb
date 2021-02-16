require 'rails_helper'

RSpec.describe BillPayments::Processor do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }

  describe '#new' do
    pending
  end
end
