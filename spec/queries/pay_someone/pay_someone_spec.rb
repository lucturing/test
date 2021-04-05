require 'rails_helper'

RSpec.describe PaySomeone::Query do
  let(:account) { create(:account) }
  let!(:rel) do
    Relationship.create_couple(
      user: account.users.first, partner: account.users.last
    )
  end
  let(:user) { account.users.first }

  subject { described_class.new(user: user, filter: 'upcoming') }

  describe '#results' do
    context 'with no data' do
      it 'returns the expected object' do
        expect(subject.results).to eq []
      end
    end

    context 'with data' do
      pending
    end
  end
end
