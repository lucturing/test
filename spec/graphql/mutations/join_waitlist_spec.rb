require 'rails_helper'

describe Mutations::JoinWaitlist do
  let!(:waitlist) { Waitlist.create(name: 'boogaloo') }
  let(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) do
    described_class.new(
      object: nil,
      context: ctx,
      field: nil
    )
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { { } }

      it 'returns an error response' do
        expect(subject.resolve(list: 'boogaloo')).to eq OpenStruct.new(
          user: nil,
          errors: [{
            path: ['attributes', 'user'],
            message: 'must be signed in'
          }]
        )
      end
    end

    context 'with an authenticated user' do
      it 'returns an error if the waitlist cant be found' do
        expect(subject.resolve(list: 'crazy')).to eq OpenStruct.new(
          user: nil,
          errors: [{
            path: ['attributes', 'list'],
            message: 'does not exist'
          }]
        )
      end

      it 'creates the waitlist membership with the correct response if valid' do
        expect(subject.resolve(list: 'boogaloo')).to eq OpenStruct.new(
          user: user.reload,
          errors: []
        )
      end

      it 'returns a successful response if the user is already enrolled' do
        user.user_waitlists.create(waitlist: waitlist)
        expect(subject.resolve(list: 'boogaloo')).to eq OpenStruct.new(
          user: user.reload,
          errors: []
        )
      end
    end
  end
end