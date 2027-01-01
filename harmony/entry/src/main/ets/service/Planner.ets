import {
  Activity,
  DomainIds,
  PlanItem,
  primaryDomainOf
} from '../model/Models';

interface RankedActivity {
  activity: Activity;
  score: number;
}

export function stableHash(text: string): number {
  let hash: number = 7;
  for (let index: number = 0; index < text.length; index++) {
    hash = (hash * 31 + text.charCodeAt(index)) % 2147483647;
  }
  return hash;
}

function containsId(items: Activity[], activityId: string): boolean {
  for (let index: number = 0; index < items.length; index++) {
    if (items[index].id === activityId) {
      return true;
    }
  }
  return false;
}

function containsDomain(items: Activity[], domain: string): boolean {
  for (let index: number = 0; index < items.length; index++) {
    if (primaryDomainOf(items[index]) === domain) {
      return true;
    }
  }
  return false;
}

function includesText(values: string[], wanted: string): boolean {
  for (let index: number = 0; index < values.length; index++) {
    if (values[index] === wanted) {
      return true;
    }
  }
  return false;
}

function reasonFor(activity: Activity): string {
  const domain: string = primaryDomainOf(activity);
  const adultText: string = activity.canSolo ? '可以自己试试，也可以和家长一起' : '需要家长在旁边一起';
  return '动一动「' + domain + '」 · 约 ' + activity.estimatedMinutes.toString() + ' 分钟 · ' + adultText;
}

/**
 * Pure, deterministic plan builder. The three agreements depend only on the
 * child's age band, the date and today's replaced activities. Completed
 * activities are marked afterwards, so practising from the library never
 * reshuffles today's agreements.
 */
export function buildDailyPlan(
  activities: Activity[],
  ageBand: string,
  dateKey: string,
  excludedIds: string[],
  completedIds: string[]
): PlanItem[] {
  const pool: Activity[] = activities.filter((activity: Activity) => {
    return activity.ageBand === ageBand && !includesText(excludedIds, activity.id);
  });
  const selected: Activity[] = [];

  const seed: string = ageBand + '|' + dateKey + '|';
  const ranked: RankedActivity[] = pool.map((activity: Activity): RankedActivity => {
    return {
      activity: activity,
      score: stableHash(seed + activity.id)
    };
  });
  ranked.sort((left: RankedActivity, right: RankedActivity): number => {
    if (left.score === right.score) {
      return left.activity.id < right.activity.id ? -1 : 1;
    }
    return left.score - right.score;
  });

  for (let domainIndex: number = 0; domainIndex < DomainIds.ALL.length && selected.length < 3; domainIndex++) {
    const domain: string = DomainIds.ALL[domainIndex];
    if (containsDomain(selected, domain)) {
      continue;
    }
    for (let rankIndex: number = 0; rankIndex < ranked.length; rankIndex++) {
      const candidate: Activity = ranked[rankIndex].activity;
      if (primaryDomainOf(candidate) === domain && !containsId(selected, candidate.id)) {
        selected.push(candidate);
        break;
      }
    }
  }

  for (let rankIndex: number = 0; rankIndex < ranked.length && selected.length < 3; rankIndex++) {
    const candidate: Activity = ranked[rankIndex].activity;
    if (!containsId(selected, candidate.id)) {
      selected.push(candidate);
    }
  }

  return selected.map((activity: Activity): PlanItem => {
    return {
      activity: activity,
      completed: includesText(completedIds, activity.id),
      reason: reasonFor(activity)
    };
  });
}
