require 'rails_helper'

describe Mutations::VerifyPasswordReset do
  let(:subject) { described_class.new }
  let(:code) { '1234' }

  describe '#resolve' do
    it 'requires a two factor auth code' do
      expect { subject.resolve }.to raise_error ArgumentError
      expect { subject.resolve(code: '1234') }.to_not raise_error
    end

    it 'returns an error response if the auth code is incorrect' do
    end
  end
end
