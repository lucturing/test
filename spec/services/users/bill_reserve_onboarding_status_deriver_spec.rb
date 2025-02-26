require 'rails_helper'

RSpec.describe Users::BillReserveOnboardingStatusDeriver do
  let(:user) { create(:user) }
  let(:account) { create :account, owners: [user] }
  let(:subject) { described_class.new(user:, account:) }

  describe '#status' do
    context 'user has not funded the account' do
      context 'no bills have been created' do
        it 'returns "no_bills"' do
          expect(subject.status).to eq(described_class::NO_BILLS)
        end
      end

      context 'one bill has been created' do
        let!(:bill) { create :bill, reserve_mode: 'manual', account: }

        it 'returns "one_bill"' do
          expect(subject.status).to eq(described_class::ONE_BILL)
        end
      end

      context 'multiple bills have been created' do
        let!(:bills) { create_list :bill, 2, reserve_mode: 'manual', account: }

        it 'returns "unfunded_bills"' do
          expect(subject.status).to eq(described_class::UNFUNDED_BILLS)
        end

        context 'an active automation exists' do
          let!(:automation) do
            create :automation, activated_at: Time.current, account:
          end
          it 'returns "catch_up"' do
            expect(subject.status).to eq described_class::CATCH_UP
          end
        end

        context 'an active automation exists but the user dismissed the prompt < 5 days ago' do
          let!(:automation) do
            create :automation, activated_at: Time.current, account:
          end
          before do
            user.update(preferences: user.preferences.merge(
              FTE::Names.bill_automation_catchup(account.id) =>
              1.day.ago.iso8601
            ))
          end
          it 'returns nothing' do
            expect(subject.status).to be nil
          end
        end

        context 'an active automation exists and the user dismissed the prompt > 5 days ago' do
          let!(:automation) do
            create :automation, activated_at: Time.current, account:
          end
          before do
            user.update(preferences: user.preferences.merge(
              FTE::Names.bill_automation_catchup(account.id) =>
              1.day.ago.iso8601
            ))
          end
          it 'returns nothing' do
            expect(subject.status).to be nil
          end
        end
      end

      context 'multiple bills have been created and are funded' do
        let!(:bills) do
          create_list :bill, 2, :funded, reserve_mode: 'manual', account:
        end

        context 'active automation exists' do
          let!(:automation) do
            create :automation, activated_at: Time.current, account:
          end
          it 'returns NOTHING' do
            expect(subject.status).to be nil
          end
        end

        context 'no active automation' do
          it 'returns "automation_plus"' do
            expect(subject.status).to eq described_class::AUTOMATION_PLUS
          end
        end
      end

      context 'bills are funded and suggestions exist' do
        let!(:bills) do
          create_list :bill, 2, :funded, reserve_mode: 'manual', account:
        end
        let!(:suggestions) do
          create :recurring_item_stream, flow: 'bill', source: account
        end

        it 'returns "bill_identifier"' do
          expect(subject.status).to eq described_class::BILL_IDENTIFIER
        end
      end
    end

    context 'user has funded the account more than 14 days ago' do
      let(:account) do
        create :account, owners: [user], initially_funded_at: 15.days.ago
      end

      context 'active automation exists' do
        let!(:automation) do
          create :automation, activated_at: Time.current, account:
        end
        it 'returns NOTHING' do
          expect(subject.status).to be nil
        end
      end

      context 'no active automation' do
        it 'returns "automation_plus"' do
          expect(subject.status).to eq described_class::AUTOMATION_PLUS
        end
      end
    end
  end
end
