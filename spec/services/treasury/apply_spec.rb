require 'rails_helper'

RSpec.describe Treasury::Apply do
  let(:subject) { described_class.new }

  describe 'RESOURCE' do
    it 'should return the expected value' do
      expect(Treasury::Apply::RESOURCE).to eq '/apply/account_application'
    end
  end
end
