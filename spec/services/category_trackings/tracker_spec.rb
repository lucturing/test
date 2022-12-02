require 'rails_helper'

RSpec.describe CategoryTrackings::Tracker do
  # let(:account) { create(:account, team: create(:team)) }
  # let(:user) { account.users.first }
  # let(:partner) { account.users.last }
  # let!(:relationship) do
  #   Relationship.create_couple(user: user, partner: partner)
  # end
  # let(:transaction) do
  #   create(:tran, account: account, amount_in_cents: -123, name: 'Bojangles')
  # end
  # let(:category) { transaction.category }
  # let(:subject) do
  #   described_class.new(user: user, category: category, account: account)
  # end
  # before { user.update(cohort_features: %w[category_threshold_notif]) }
  # describe '#new' do
  #   it 'requires an user and category arguments' do
  #     expect { described_class.new }.to raise_error ArgumentError
  #     expect { described_class.new(user: user) }.to raise_error ArgumentError
  #     expect { subject }.to_not raise_error
  #   end
  # end
  # describe '#process' do
  #   context 'weekly trackings' do
  #     let!(:category_tracking) do
  #       create(
  #         :category_tracking,
  #         category: category,
  #         scope: 'week',
  #         amount_in_cents: 200,
  #         creator: user,
  #         last_editor: user
  #       )
  #     end
  #     it 'doesnt call to handle weekly if there is no weekly tracking' do
  #       category_tracking.destroy
  #       expect(subject).to_not receive(:handle_weekly)
  #       subject.process
  #     end
  #     it 'calls to handle weekly if there is a weekly tracking and theyre under the limit' do
  #       expect(subject).to receive(:handle_weekly)
  #       subject.process
  #     end
  #     it 'doesnt call to handle weekly if the user is over the notification limit' do
  #       expect(subject).to receive(:scoped_events_between).with(
  #         scope: 'week'
  #       ).and_return [ActivityEvent.new, ActivityEvent.new, ActivityEvent.new]
  #       expect(subject).to_not receive(:handle_weekly)
  #       subject.process
  #     end
  #   end
  #   context 'monthly trackings' do
  #     let!(:category_tracking) do
  #       create(
  #         :category_tracking,
  #         category: category,
  #         scope: 'month',
  #         amount_in_cents: 200,
  #         creator: user,
  #         last_editor: user
  #       )
  #     end
  #     it 'doesnt call to handle monthly if there is no monthly tracking' do
  #       category_tracking.destroy
  #       expect(subject).to_not receive(:handle_monthly)
  #       subject.process
  #     end
  #     it 'calls to handle monthly if there is a monthly tracking and theyre under the limit' do
  #       expect(subject).to receive(:handle_monthly)
  #       subject.process
  #     end
  #     it 'doesnt call to handle monthly if the user is over the notification limit' do
  #       expect(subject).to receive(:scoped_events_between).with(
  #         scope: 'month'
  #       ).and_return [ActivityEvent.new, ActivityEvent.new, ActivityEvent.new]
  #       expect(subject).to_not receive(:handle_monthly)
  #       subject.process
  #     end
  #   end
  # end
  # describe '#handle_weekly' do
  #   let(:desired_perc) { 82 }
  #   let(:trans_amount) do
  #     (category_tracking.amount_in_cents * (desired_perc.to_f / 100) * -1).to_i
  #   end
  #   let!(:category_tracking) do
  #     create(
  #       :category_tracking,
  #       category: category,
  #       scope: 'week',
  #       amount_in_cents: 200,
  #       creator: user,
  #       last_editor: user
  #     )
  #   end
  #   before { transaction.update(amount_in_cents: trans_amount) }
  #   it 'returns if theres no weekly tracking' do
  #     category_tracking.destroy
  #     expect(Budgets::Tracking).to_not receive(:new)
  #     subject.process
  #   end
  #   it 'returns if theres no weekly tracking budget set' do
  #     category_tracking.update!(amount_in_cents: 0)
  #     expect(Budgets::Tracking).to_not receive(:new)
  #     subject.process
  #   end
  #   it 'generates an activity event if the user is over the threshold' do
  #     subject.process
  #     expect(subject.week_event.user).to eq user
  #     expect(
  #       subject.week_event.event
  #     ).to eq Activity::CategoryTrackings::ThresholdWarning::EVENT
  #     expect(subject.week_event.meta).to eq(
  #       {
  #         'id' => category_tracking.id,
  #         'account_id' => account.id,
  #         'perc' => desired_perc,
  #         'amount_in_cents' => trans_amount,
  #         'scope' => 'week'
  #       }
  #     )
  #   end
  #   it 'doesnt generate an event if the user is under the threshold' do
  #     transaction.update(amount_in_cents: 1)
  #     expect { subject.process }.to_not change(ActivityEvent, :count)
  #   end
  # end
  # describe '#handle_monthly' do
  #   let(:desired_perc) { 82 }
  #   let(:trans_amount) do
  #     (category_tracking.amount_in_cents * (desired_perc.to_f / 100) * -1).to_i
  #   end
  #   let!(:category_tracking) do
  #     create(
  #       :category_tracking,
  #       category: category,
  #       scope: 'month',
  #       amount_in_cents: 200,
  #       creator: user,
  #       last_editor: user
  #     )
  #   end
  #   before { transaction.update(amount_in_cents: trans_amount) }
  #   it 'returns if theres no monthly tracking' do
  #     category_tracking.destroy
  #     expect(Budgets::Tracking).to_not receive(:new)
  #     subject.process
  #   end
  #   it 'returns if theres no monthly tracking budget set' do
  #     category_tracking.update!(amount_in_cents: 0)
  #     expect(Budgets::Tracking).to_not receive(:new)
  #     subject.process
  #   end
  #   it 'generates an activity event if the user is over the threshold' do
  #     subject.process
  #     expect(subject.month_event.user).to eq user
  #     expect(
  #       subject.month_event.event
  #     ).to eq Activity::CategoryTrackings::ThresholdWarning::EVENT
  #     expect(subject.month_event.meta).to eq(
  #       {
  #         'id' => category_tracking.id,
  #         'account_id' => account.id,
  #         'perc' => desired_perc,
  #         'amount_in_cents' => trans_amount,
  #         'scope' => 'month'
  #       }
  #     )
  #   end
  #   it 'doesnt generate an event if the user is under the threshold' do
  #     transaction.update(amount_in_cents: 1)
  #     expect { subject.process }.to_not change(ActivityEvent, :count)
  #   end
  # end
  # describe '#scoped_events_between' do
  #   let!(:ae1) do
  #     ActivityEvent.create(
  #       user: user,
  #       event: Activity::CategoryTrackings::ThresholdWarning::EVENT,
  #       meta: {
  #         scope: 'month'
  #       }
  #     )
  #   end
  #   let!(:ae2) do
  #     ActivityEvent.create(
  #       user: user,
  #       event: Activity::CategoryTrackings::ThresholdWarning::EVENT,
  #       meta: {
  #         scope: 'week'
  #       }
  #     )
  #   end
  #   let!(:ae3) do
  #     ActivityEvent.create(
  #       user: user,
  #       event: Activity::CategoryTrackings::ThresholdWarning::EVENT,
  #       meta: {
  #         scope: 'week'
  #       },
  #       created_at: 1.week.ago
  #     )
  #   end
  #   it 'returns the expected events for the week' do
  #     expect(subject.scoped_events_between(scope: 'week').to_a).to eq [ae2]
  #   end
  #   it 'returns the expected events for the month' do
  #     expect(subject.scoped_events_between(scope: 'month').to_a).to eq [ae1]
  #   end
  # end
  # describe '#week_groupings' do
  #   it 'returns the correct dates for february' do
  #     Timecop.freeze('2020-02-02') do
  #       expect(subject.week_groupings).to eq [
  #            [1, 7],
  #            [8, 14],
  #            [15, 21],
  #            [22, 29]
  #          ]
  #     end
  #   end
  #   it 'returns the correct dates for september' do
  #     Timecop.freeze('2020-09-02') do
  #       expect(subject.week_groupings).to eq [
  #            [1, 7],
  #            [8, 14],
  #            [15, 21],
  #            [22, 28],
  #            [29, 30]
  #          ]
  #     end
  #   end
  #   it 'returns the correct dates for october' do
  #     Timecop.freeze('2020-10-02') do
  #       expect(subject.week_groupings).to eq [
  #            [1, 7],
  #            [8, 14],
  #            [15, 21],
  #            [22, 28],
  #            [29, 31]
  #          ]
  #     end
  #   end
  # end
  # describe '#this_week_range' do
  #   it 'returns the correct response' do
  #     Timecop.freeze('2020-12-29') do
  #       expect(subject.this_week_range).to eq [
  #            Date.parse('2020-12-29'),
  #            Date.parse('2020-12-31')
  #          ]
  #     end
  #   end
  # end
end
