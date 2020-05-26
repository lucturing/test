require 'rails_helper'

describe Resolvers::Alerts do
  let!(:user) { create(:user) }
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end
  let!(:alert) { create(:alert, user: user) }

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
            .count
        ).to eq 0
      end
    end

    context 'with an authenticated user' do
      it 'returns alerts a user has' do
        expect(subject.resolve.to_a.map { |a| a[:title] }).to match_array(
          ['Fund your account', alert.title]
        )
      end
    end
  end
end
