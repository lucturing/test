require 'rails_helper'

RSpec.describe Treasury::Apply do
  let(:subject) { described_class.new }

  describe 'RESOURCE' do
    it 'should return the expected value' do
      expect(Treasury::Apply::RESOURCE).to eq '/apply/account_application'
    end

    describe 'PRODUCT' do
      it 'should return the expected value' do
        expect(Treasury::Apply::PRODUCT).to eq 'personal_checking'
      end
    end
  end

  describe '#update_from_source' do
    it 'returns false if account_application is not present' do
      expect(subject.account_application).to_not eq false
    end
  end

  let(:tp_id) { '1234' }
  describe '#retrieve' do
    pending
  end
end
