require 'rails_helper'

RSpec.describe Referrals::CreateReferralLog do
  let(:user) { create :user }
  let(:link) { create :referral_link, owner: user }
  let(:user_agent) { nil }
  let(:ip) { nil }
  let(:uuid_v4_matcher) do
    /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/
  end
  subject do
    described_class.new(link: link, user_agent: user_agent, ip_address: ip)
  end

  describe '#process' do
    it 'creates a new referral log from the params' do
      expect { subject.process }.to change { ReferralLog.count }.by(1)

      expect(ReferralLog.last).to have_attributes(
        token: a_string_matching(uuid_v4_matcher),
        referral_link: link,
        user_agent: nil,
        os: 'Unknown',
        ip_address: nil
      )
    end

    it 'processes the parent links fraud analysis' do
      analyzer_double = instance_double('::Fraud::Referrals::LinkAnalyzer')
      expect(::Fraud::Referrals::LinkAnalyzer).to receive(:new)
        .with(link) { analyzer_double }
      expect(analyzer_double).to receive(:process)

      subject.process
    end

    context 'with IP address and user agent' do
      let(:user_agent) do
        'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_5) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/84.0.4147.125 Safari/537.36'
      end
      let(:ip) { '10.33.187.161' }
      it 'creates a new referral log from the params' do
        expect { subject.process }.to change { ReferralLog.count }.by(1)

        expect(ReferralLog.last).to have_attributes(
          token: a_string_matching(uuid_v4_matcher),
          referral_link: link,
          user_agent: user_agent,
          os: 'macOS',
          ip_address: ip
        )
      end
    end
  end
end
