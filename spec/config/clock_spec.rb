require 'rails_helper'
require 'clockwork/test'

describe Clockwork do
  after(:each) { Clockwork::Test.clear! }

  describe 'Ten Minute Tasks' do
    let(:job_name) { '10 Minute Tasks' }

    (0..23).map do |hr|
      %w[00 10 20 30 40 50].map do |min|
        it "runs at #{hr}:#{min}" do
          Timecop.freeze(Time.parse("2023-01-03 #{hr}:#{min} UTC")) do
            expect_any_instance_of(Maintenance::Tasks).to receive(
              :run_ten_minutes
            ).and_call_original
            Clockwork::Test.run(max_ticks: 1)
            expect(Clockwork::Test.ran_job?(job_name)).to eq true
            expect(Clockwork::Test.times_run(job_name)).to eq 1
            expect(Clockwork::Test.block_for(job_name).call).to eq true
          end
        end
      end
    end
  end

  describe 'Hourly Maintenance Tasks' do
    let(:job_name) { 'Hourly Maintenance Tasks' }

    (0..23).map do |hr|
      it "runs at #{hr}:00" do
        Timecop.freeze(Time.parse("2018-02-27 #{hr}:00 UTC")) do
          expect_any_instance_of(Maintenance::Tasks).to receive(:run_hourly)
            .and_call_original
          Clockwork::Test.run(max_ticks: 1)
          expect(Clockwork::Test.ran_job?(job_name)).to eq true
          expect(Clockwork::Test.times_run(job_name)).to eq 1
          expect(Clockwork::Test.block_for(job_name).call).to eq true
        end
      end
    end
  end

  describe 'Daily Maintenance Tasks' do
    let(:job_name) { 'Daily Maintenance Tasks' }

    it 'runs at 5am Est' do
      Timecop.freeze(Time.parse('2018-02-27 05:00 EST')) do
        expect_any_instance_of(Maintenance::Tasks).to receive(:run_daily)
          .and_call_original
        Clockwork::Test.run(max_ticks: 1)
        expect(Clockwork::Test.ran_job?(job_name)).to eq true
        expect(Clockwork::Test.times_run(job_name)).to eq 1
        expect(Clockwork::Test.block_for(job_name).call).to eq true
      end
    end

    ((0..23).to_a - [5]).map do |hr|
      it "doenst run at #{hr}:00" do
        Timecop.freeze(Time.parse("2018-02-27 #{hr}:00 EST")) do
          expect_any_instance_of(Maintenance::Tasks).to_not receive(:run_daily)
          Clockwork::Test.run(max_ticks: 1)
          expect(Clockwork::Test.ran_job?(job_name)).to eq false
          expect(Clockwork::Test.times_run(job_name)).to eq 0
          expect(Clockwork::Test.block_for(job_name).call).to eq nil
        end
      end
    end
  end
end
