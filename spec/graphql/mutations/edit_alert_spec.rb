require 'rails_helper'

describe Mutations::EditAlert do
  let(:user) { create(:user) }
  let!(:alert) { create(:alert, user: user) }

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(
      object: nil,
      context: context,
      field: nil
    )
  end

  describe '#resolve' do
    context 'with an unauthenticated user' do
      let(:context) { { current_user: nil } }

      it 'returns an error response' do
        expect(subject.resolve(id: alert.id, action: 'dismiss')).to eq OpenStruct.new(
          alert: nil,
          errors: [{
            path: ['attributes', 'user'],
            message: 'must be signed in'
          }]
        )
      end
    end

    context 'with an authenticated user' do
      it 'returns an error if the alert cant be found' do
        expect(subject.resolve(id: 1234, action: 'dismiss')).to eq OpenStruct.new(
          alert: nil,
          errors: [{
            path: ['attributes', 'id'],
            message: 'could not be found'
          }]
        )
      end

      it 'dismisses the alert' do
        expect(alert.status).to eq 'active'
        subject.resolve(id: alert.id, action: 'dismiss')
        expect(alert.reload.status).to eq 'dismissed'
      end

      it 'actions the alert' do
        expect(alert.status).to eq 'active'
        subject.resolve(id: alert.id, action: 'action')
        expect(alert.reload.status).to eq 'actioned'
      end
    end
  end
end