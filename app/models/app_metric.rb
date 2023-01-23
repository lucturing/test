# == Schema Information
#
# Table name: app_metrics
#
#  id         :bigint           not null, primary key
#  ends_at    :datetime         not null
#  metrics    :jsonb            not null
#  range      :string           default("day"), not null
#  starts_at  :datetime         not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_app_metrics_on_range_and_starts_at_and_ends_at  (range,starts_at,ends_at)
#
class AppMetric < ApplicationRecord
  class << self
    def today
      find_by(
        range: 'day',
        starts_at: Time.current.beginning_of_day,
        ends_at: Time.current.end_of_day
      ) || capture
    end

    def capture(
      range: 'day',
      starts_at: Time.current.beginning_of_day,
      ends_at: Time.current.end_of_day
    )
      metric = find_by(range: range, starts_at: starts_at, ends_at: ends_at)
      if metric
        metric.update(
          metrics:
            metric.metrics.with_indifferent_access.merge(metric.metric_params)
        )
      else
        metric = create(range: range, starts_at: starts_at, ends_at: ends_at)
      end

      metric
    end
  end

  before_create :record_metrics

  def capture
    update(metrics: metric_params)
  end

  def record_metrics
    self.metrics = metric_params
  end

  def metric_params
    {
      total_user_count: User.count,
      total_account_count: Account.count,
      open_account_count: Account.not_closed.count,
      new_user_count: new_user_count,
      new_relationship_count: new_relationship_count
    }
  end

  def new_user_count
    User.where(created_at: starts_at..ends_at).count
  end

  def new_relationship_count
    Relationship.where(created_at: starts_at..ends_at).count
  end

  def reset_metric(metric)
    new_metrics = metrics
    new_metrics[metric.to_s] = send(metric.to_sym)
    begin
      update(metrics: new_metrics)
    rescue StandardError
      nil
    end
  end

  def increment(metric:, amount:)
    new_metrics = metrics
    new_value = metrics[metric.to_s].to_i + amount
    new_metrics[metric.to_s] = new_value
    begin
      update(metrics: new_metrics)
    rescue StandardError
      nil
    end

    # if metric.to_s == 'new_relationship_count' && new_value.in?([25, 50, 100])
    #   Users::AdminCelebratoryNotifJob.perform_later(count: new_value)
    # end
    self
  end

  def decrement(metric:, amount:)
    new_metrics = metrics
    new_value = metrics[metric.to_s].to_i - amount
    return false if new_value < 0

    new_metrics[metric.to_s] = new_value
    begin
      update(metrics: new_metrics)
    rescue StandardError
      nil
    end

    self
  end
end
