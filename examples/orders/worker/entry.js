import Worker from "./build/index.js";
import { withNamespaces } from "../../namespaces.js";

export { OrderChannel } from "./build/index.js";
export default withNamespaces(Worker, { ORDER_CHANNEL: "OrderChannel" });
