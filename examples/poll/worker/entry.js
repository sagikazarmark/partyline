import Worker, { PollObject as Poll } from "./build/index.js";
import { withNamespaces } from "../../namespaces.js";

export { ActivityChannel } from "./build/index.js";
// PollObject also publishes to the activity channel when its alarm resets the poll.
export const PollObject = withNamespaces(Poll, { ACTIVITY_CHANNEL: "ActivityChannel" });
export default withNamespaces(Worker, {
  POLL_OBJECT: "PollObject",
  ACTIVITY_CHANNEL: "ActivityChannel",
});
