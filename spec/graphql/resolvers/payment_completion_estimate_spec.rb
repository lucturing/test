require 'rails_helper'

describe Resolvers::PaymentCompletionEstimate do
  let(:subject) { described_class.new(object: nil, context: {}, field: nil) }

  describe '#resolve' do
    context 'for ACH transfers' do
      let(:params) do
        { payment_type: 'ach', send_on: Date.current, service: 'standard' }
      end

      it 'uses the completion estimator' do
        expect(subject.resolve(params)).to eq({})
      end
    end
  end
end
