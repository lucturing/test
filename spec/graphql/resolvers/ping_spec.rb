require 'rails_helper'

describe Resolvers::Ping do
  let(:subject) { described_class.new(object: nil, context: {}, field: nil) }

  describe '#resolve' do
    it 'returns ok' do
      expect(subject.resolve).to eq true
    end
  end
end
