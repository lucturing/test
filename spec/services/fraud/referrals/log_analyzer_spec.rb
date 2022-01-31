require 'rails_helper'

RSpec.describe Fraud::Referrals::LogAnalyzer do
  let(:log) { create :referral_log }
  subject { described_class.new(log) }
  describe '#process' do
    it 'defaults to low risk' do
      expect { subject.process }.to change { log.low_risk? }
        .from(false)
        .to(true)
    end
  end
end
