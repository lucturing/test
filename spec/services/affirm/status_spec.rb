require 'rails_helper'

RSpec.describe Affirm::Status do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }

  subject { described_class.new(user: user) }

  describe '#needs_opt_in?' do
    it 'returns true by default' do
      expect(subject.needs_opt_in?).to eq true
    end

    describe 'when user has already opted-in' do
      let!(:opt_in_record) do
        create :data_sharing_opt_in,
               opted_in_at: Time.current,
               user: user,
               partner: 'affirm'
      end

      it 'returns false' do
        expect(subject.needs_opt_in?).to eq false
      end
    end

    describe 'when user has already opted-out' do
      let!(:opt_in_record) do
        create :data_sharing_opt_in,
               opted_out_at: Time.current,
               user: user,
               partner: 'affirm'
      end

      it 'returns false' do
        binding.pry
        expect(subject.needs_opt_in?).to eq false
      end
    end
  end
end
