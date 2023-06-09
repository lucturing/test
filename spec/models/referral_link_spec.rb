# == Schema Information
#
# Table name: referral_links
#
#  id                    :bigint           not null, primary key
#  admin_note            :string
#  consumed_at           :datetime
#  deactivated_at        :datetime
#  flag_level            :string
#  flagged_at            :datetime
#  last_snoozed_at       :datetime
#  max_conversion_count  :integer
#  owner_type            :string           not null
#  previously_flagged_at :datetime
#  slug                  :string           not null
#  snooze_until          :datetime
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  owner_id              :integer          not null
#  referral_offer_id     :integer          not null
#  team_id               :integer
#
# Indexes
#
#  by_deactivated_for_owner_idx                            (owner_id,owner_type,deactivated_at)
#  index_referral_links_on_consumed_at_and_deactivated_at  (consumed_at,deactivated_at)
#  index_referral_links_on_deactivated_at                  (deactivated_at)
#  index_referral_links_on_flagged_at                      (flagged_at)
#  index_referral_links_on_owner_id_and_owner_type         (owner_id,owner_type)
#  index_referral_links_on_owner_id_and_team_id            (owner_id,team_id) UNIQUE WHERE (team_id IS NOT NULL)
#  index_referral_links_on_referral_offer_id               (referral_offer_id)
#  index_referral_links_on_slug                            (slug) UNIQUE
#
require 'rails_helper'

RSpec.describe ReferralLink, type: :model do
  subject { create :referral_link }

  describe 'uniqueness validations' do
    let(:user) { create :user, :with_partner }
    let(:partner) { user.onboarding_partner }
    let!(:team) { create :team, members: [user, partner] }

    it 'allows multiple referral links per user', :aggregate_failures do
      link1 = create(:referral_link, owner: user)
      link2 = create(:referral_link, owner: user)
      expect(link1).to be_persisted
      expect(link2).to be_persisted
    end

    it 'allows only one referral link per user + their team',
       :aggregate_failures do
      link1 = build(:referral_link, owner: user, team_id: team.id)
      link2 = build(:referral_link, owner: user, team_id: team.id)

      expect { link1.save! }.to_not raise_error
      expect { link2.save! }.to raise_error(
        ActiveRecord::RecordInvalid,
        'Validation failed: Owner has already been taken'
      )
    end
  end

  describe '#deactivate' do
    it 'records timestamp & deactivation reason' do
      expect { subject.deactivate(reason: 'Fraud detected 🚨') }.to(
        change { subject.attributes.values_at('deactivated_at', 'admin_note') }
          .from([nil, nil])
          .to([a_kind_of(Time), 'Deactivated: Fraud detected 🚨'])
      )
    end

    it 'records system log' do
      expect { subject.deactivate(reason: 'Pure spite') }.to(
        change { SystemLog.count }.by(1)
      )
      expect(SystemLog.last).to have_attributes(
        source: subject,
        context: 'info',
        event: 'referral_link_deactivated',
        data: {
          'reason' => 'Pure spite'
        }
      )
    end

    it 'does not send a deactivation email by default' do
      expect(ReferralMailer).to_not receive(:deactivated_referral_link)
      subject.deactivate(reason: 'Pure spite')
    end

    it 'sends a deactivation email if fraud is suspected' do
      mail = double('im a email')
      expect(mail).to receive(:deliver)
      expect(ReferralMailer).to receive(:deactivated_referral_link)
        .with(recipient: subject.owner) { mail }
      subject.deactivate(reason: 'Pure spite', fraud_suspected: true)
    end
  end

  describe '#reactivate' do
    let(:deactivated_at) { 1.day.ago }
    let(:today) { Time.current.strftime('%m/%d/%Y') }

    it 'does nothing with an already active link' do
      expect { subject.reactivate(reason: 'iono') }.to_not(
        change { subject.attributes }
      )
    end

    context 'with a deactivated link' do
      before do
        subject.update!(
          deactivated_at: deactivated_at,
          admin_note: 'Auto-flagged for fraud'
        )
      end

      it 'clears timestamp & sets reactivation reason' do
        expect do
          subject.reactivate(reason: 'Not actual fraud, just an influencer')
        end.to(
          change do
            subject.attributes.values_at('deactivated_at', 'admin_note')
          end.to(
            [
              nil,
              "Reactivated on #{today}: Not actual fraud, just an influencer"
            ]
          )
        )
      end

      it 'records system log' do
        expect { subject.reactivate(reason: 'Nepotism') }.to(
          change { SystemLog.count }.by(1)
        )
        expect(SystemLog.last).to have_attributes(
          source: subject,
          context: 'info',
          event: 'referral_link_reactivated',
          data: {
            'reason' => 'Nepotism'
          }
        )
      end
    end
  end

  describe '#flag' do
    it 'records timestamp, flag level, previously flagged at & note' do
      expect do
        subject.flag(
          level: :medium_risk,
          reason: 'Impressions exceeded 24hr limit'
        )
      end.to(
        change do
          subject.attributes.values_at(
            'flagged_at',
            'flag_level',
            'previously_flagged_at',
            'admin_note'
          )
        end.to(
          [
            a_kind_of(Time),
            'medium_risk',
            nil,
            'ReferralLink flag level set to medium_risk: Impressions exceeded 24hr limit'
          ]
        )
      )
    end

    it 'records system log' do
      subject.update!(
        flagged_at: 3.days.ago,
        flag_level: :low_risk,
        admin_note: 'nothing to see here'
      )
      expect { subject.flag(level: :high_risk, reason: 'hella sus') }.to(
        change { SystemLog.count }.by(1)
      )
      expect(SystemLog.last).to have_attributes(
        source: subject,
        context: 'info',
        event: 'referral_link_flag_changed',
        data: {
          'flag_level' => 'high_risk',
          'previous_flag_level' => 'low_risk',
          'reason' => 'hella sus'
        }
      )
    end
  end

  describe '#snooze' do
    let(:until_time) { 1.week.from_now.beginning_of_minute }
    it 'records timestamps' do
      expect do
        subject.snooze(
          until_time: until_time,
          reason: "They're having a moment"
        )
      end.to(
        change do
          subject.attributes.values_at(
            'snooze_until',
            'last_snoozed_at',
            'admin_note'
          )
        end.to(
          [
            until_time,
            a_kind_of(Time),
            "ReferralLink snoozed: They're having a moment"
          ]
        )
      )
    end

    it 'records system log' do
      expect { subject.snooze(until_time: until_time, reason: 'im tired') }.to(
        change { SystemLog.count }.by(1)
      )

      expect(SystemLog.last).to have_attributes(
        source: subject,
        context: 'info',
        event: 'referral_link_flagging_snoozed',
        data: {
          'flag_level' => subject.flag_level,
          'reason' => 'im tired'
        }
      )
    end
  end
end
