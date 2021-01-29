require 'rails_helper'

RSpec.describe Transfers::TransfersErrors do
  it 'exposes TRANSFER_ERRORS' do
    expect(Transfers::TransfersErrors::TRANSFERS_ERRORS).to be_a Hash
  end
end
