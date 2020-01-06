require 'rails_helper'

RSpec.describe Maintenance::Tasks do
  let(:subject) { Maintenance::Tasks.new }
  let(:p_time_start) { Time.now.utc.in_time_zone("Pacific Time (US & Canada)").beginning_of_day }

  describe '#run_daily' do
    it 'enqueue the expected daily jobs' do
      expect(Alerter::ExpireJob).to receive(:perform_later)
      subject.run_daily
    end
  end
end