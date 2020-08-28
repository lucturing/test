require 'rails_helper'

describe Mutations::SendPasswordReset do
  let(:pfm_user) { create(:pfm_user, password: 'P@ssw0rd') }
  let!(:user) { create(:user, pfm_user: pfm_user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'always returns a response of ok' do
      expect(subject.resolve(email: '')).to eq OpenStruct.new(ok: true)
      expect(subject.resolve(email: user.email)).to eq OpenStruct.new(ok: true)
    end

    it 'returns an error if no email address is provided' do
      expect { subject.resolve }.to raise_error ArgumentError
    end

    it 'expects an email address' do
      expect { subject.resolve(email: user.email) }.to_not raise_error
    end
  end

  describe '#response' do
    it 'returns ok' do
      expect(subject.response).to eq OpenStruct.new(ok: true)
    end
  end
end
