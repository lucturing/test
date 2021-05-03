module MathHelper
  def avg(arr, round: false)
    base = ('%.2f' % (arr.sum.to_f / arr.size)).to_f
    round ? base.round : base
  end

  def median(arr, round: false)
    return nil if arr.empty?
    sorted = arr.sort
    len = sorted.length
    base = (sorted[(len - 1) / 2] + sorted[len / 2]) / 2.0
    base = ('%.2f' % base).to_f
    round ? base.round : base
  end

  def to_delta_perc(val1, val2)
    return 'N/A' if val2 == 0
    return 'N/A' if val1 == 'N/A' || val2 == 'N/A'
    delta = (val1 - val2).to_f / val2
    ('%.2f' % (delta * 100)).to_f
  end

  def to_perc(val)
    ('%.2f' % (val * 100)).to_f
  end
end
