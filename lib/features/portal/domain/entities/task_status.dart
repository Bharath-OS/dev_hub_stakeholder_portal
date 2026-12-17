enum TaskWorkflowStatus { todo, inProgress, inReview, done }

TaskWorkflowStatus mapFirestoreTaskState(String? state) {
  switch (state) {
    case 'closed':
      return TaskWorkflowStatus.done;
    case 'in_progress':
      return TaskWorkflowStatus.inProgress;
    case 'in_review':
      return TaskWorkflowStatus.inReview;
    case 'open':
    default:
      return TaskWorkflowStatus.todo;
  }
}

String taskWorkflowStatusLabel(TaskWorkflowStatus status) {
  switch (status) {
    case TaskWorkflowStatus.todo:
      return 'To Do';
    case TaskWorkflowStatus.inProgress:
      return 'In Progress';
    case TaskWorkflowStatus.inReview:
      return 'In Review';
    case TaskWorkflowStatus.done:
      return 'Done';
  }
}