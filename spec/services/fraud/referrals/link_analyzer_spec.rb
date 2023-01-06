require 'rails_helper'

RSpec.describe Fraud::Referrals::LinkAnalyzer do
  let_it_be(:link, reload: true) { create :referral_link }
  subject { described_class.new(link) }

  describe '#process' do
    it 'defaults to low risk' do
      expect { subject.process }.to change { link.low_risk? }
        .from(false)
        .to(true)
    end

    context 'impressions' do
      context 'when more than 10 impressions have been made in the last 24 hours' do
        let_it_be(:recent_impressions) do
          create_list :referral_log, 11, referral_link: link
        end

        it 'sets to medium risk' do
          expect { subject.process }.to change { link.medium_risk? }
            .from(false)
            .to(true)
        end

        context 'link is currently snoozed' do
          before { link.snooze(until_time: 3.hours.from_now) }

          it 'sets to low risk' do
            expect { subject.process }.to_not(
              change { link.medium_risk? }.from(false)
            )
            expect(link.low_risk?).to be true
          end
        end
      end

      context 'when more than 10 impressions have been made over a longer time span' do
        let_it_be(:recent_impressions) do
          create_list :referral_log, 10, referral_link: link
        end

        let_it_be(:older_impression) do
          create :referral_log, referral_link: link, created_at: 30.hours.ago
        end

        it 'sets to low risk' do
          expect { subject.process }.to_not(
            change { link.medium_risk? }.from(false)
          )
          expect(link.low_risk?).to be true
        end
      end
    end

    context 'conversions' do
      context 'with less than or exactly 3 conversions' do
        let_it_be(:conversions) do
          create_list :referral_log, 3, :converted, referral_link: link
        end

        it 'sets to low risk' do
          expect { subject.process }.to_not(
            change { link.medium_risk? }.from(false)
          )
          expect(link.low_risk?).to be true
        end
      end

      context 'when more than 3 conversions have been made for the first time' do
        let_it_be(:conversions) do
          create_list :referral_log, 4, :converted, referral_link: link
        end

        it 'sets to medium risk' do
          expect { subject.process }.to change { link.medium_risk? }
            .from(false)
            .to(true)
        end

        context 'link is currently snoozed' do
          before { link.snooze(until_time: 3.hours.from_now) }

          it 'sets to low risk' do
            expect { subject.process }.to_not(
              change { link.medium_risk? }.from(false)
            )
            expect(link.low_risk?).to be true
          end
        end
      end

      context 'when more than 3 conversions have been made, but only 2 since last snooze' do
        let_it_be(:pre_snooze_conversions) do
          create_list :referral_log,
                      4,
                      :converted,
                      converted_at: 24.hours.ago,
                      referral_link: link
        end

        let_it_be(:post_snooze_conversions) do
          create_list :referral_log, 2, :converted, referral_link: link
        end

        before do
          link.update!(snooze_until: 3.hours.ago, last_snoozed_at: 20.hours.ago)
        end

        it 'sets to low risk' do
          expect { subject.process }.to_not(
            change { link.medium_risk? }.from(false)
          )
          expect(link.low_risk?).to be true
        end
      end

      context 'when more than 3 conversions have been made, including 4 since last snooze' do
        let_it_be(:pre_snooze_conversions) do
          create_list :referral_log,
                      4,
                      :converted,
                      converted_at: 24.hours.ago,
                      referral_link: link
        end

        let_it_be(:post_snooze_conversions) do
          create_list :referral_log, 4, :converted, referral_link: link
        end

        before do
          link.update!(snooze_until: 3.hours.ago, last_snoozed_at: 20.hours.ago)
        end

        it 'sets to medium risk' do
          expect { subject.process }.to change { link.medium_risk? }
            .from(false)
            .to(true)
        end
      end
    end
  end
end
